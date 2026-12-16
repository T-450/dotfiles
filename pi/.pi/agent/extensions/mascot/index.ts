// mascot: a sprite above Pi's editor (left end; PI_MASCOT_SIDE=right for the right) that acts out
// what the model is doing. The frames come from `pi-mascot-import SHEET` (Mega Man X5's Zero sheet;
// ~/.local/share/pi-mascot/zero: frames/*.png and poses.json); they stay on this machine. Every
// frame shares one canvas, so he keeps his size and spot from pose to pose. Drawn with the Kitty
// graphics protocol (Ghostty): each frame has its own image id and is sent once; after that Pi only
// places it from the terminal's cache (16 off-screen images: every pose but combo stays cached).
// Terminals without image support get no widget.
//
// Activity poses loop while the model does something: idle (waiting for you), think (thinking),
// talk (writing a reply: he walks), alert (a dialog waits for you: he charges his buster), and one
// per tool (read/search dash, bash W-Shredder, edit slashes, write combos, web jumps, subagents
// spin-slash, anything else the ice dive). Moments play once and then hold their last frame:
// teleport (Pi starts, or the briefing ends: he beams in), ready (a run starts), hurt (a tool
// failed; the third failure in a row makes him mad), mad (a run was aborted: shocked to one knee),
// giga (the context was compacted), win (a run finished). Left idle, he fidgets every 25-50 s.
// `/mascot` toggles it; `/mascot POSE` previews one (`/mascot win`).
//
// Briefing: while Pi plans (its active tools have neither edit nor write: pi-plan's read-only mode),
// a darkened close-up portrait cuts in at the right end (it slides in from the edge as it brightens,
// and slides out the same way), drawn in truecolor half-blocks (plain text: no image protocol). Its
// mouth moves while the model writes and it blinks every 3-6 s; in between its timer sleeps. Short
// or narrow terminals keep the sprite. Frames: PI_MASCOT_BRIEF (default
// ~/Projects/ascii-motion-projects/zero-brief/brief.json, made by that project's build.py);
// PI_MASCOT_ARMOR picks the palette (crimson, obsidian).
// `/mascot brief` previews it outside plan mode.
//
// Mode border: the input editor's border turns heavy (━) in a bright terminal color from his armor,
// so the mode reads at a glance: cyan (the helmet gem) while planning, the armor color (crimson
// red, obsidian magenta) otherwise. Bright ANSI colors, so the terminal's palette sets the shade.
// Bash mode (`!`) keeps Pi's own border.
//
// Music: zero-score, played by `pi-mascot-music` (one player per user, shared by every Pi session;
// it follows the session that spoke last). Briefing while planning, Mission (five metal movements)
// while a run works, Standby while idle (it fades out after 10 min). The quiet bed plays while you
// read (Pi writing a reply, you typed in the last 4 s, or the 20 s after a reply); the full loop while
// you wait. In-key stings land on the beat: a blip per tool (climbing with tools in a row), a bend on
// a failed tool, a sweep on abort, the victory figure when a run that used tools finishes, a soft
// tick per keystroke; alt+m plays a lick and a fidget. `/mascot music [on|off|0-100|lean|normal|full]`
// (lean: the bed only; full: the full loop always), kept in ~/.local/state/pi-mascot/music.json;
// default on at 30%. No player or no stems (zero-score's build.py): no music.
import { spawn } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { createConnection, type Socket } from "node:net";
import { homedir } from "node:os";
import { dirname, join } from "node:path";
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";
import { allocateImageId, Editor, getCapabilities, renderImage } from "@earendil-works/pi-tui";

const DIR = process.env.PI_MASCOT_DIR ??
	join(process.env.XDG_DATA_HOME ?? join(homedir(), ".local/share"), "pi-mascot", "zero");
const ROWS = Number(process.env.PI_MASCOT_ROWS) || 6; // terminal rows the sprite stands in
const SIDE = process.env.PI_MASCOT_SIDE === "right" ? "right" : "left"; // he faces right: on the left he looks in
const MARGIN = 2; // columns between the sprite and its edge
const BRIEF = process.env.PI_MASCOT_BRIEF ?? join(homedir(), "Projects/ascii-motion-projects/zero-brief/brief.json");
const ARMOR = process.env.PI_MASCOT_ARMOR ?? "crimson";
const BRIEF_MIN_WIDTH = 100; // narrower terminals keep the sprite: the portrait would crowd the text
const BRIEF_ROOM = 20; // terminal rows left for the chat and editor under the portrait
const BRIEF_TICK_MS = 110; // mouth frame time while talking
const CUT_STEPS = 6; // frames of the cut-in and cut-out
const CUT_MS = 40;
const FIDGETS = ["jump", "crescent", "dash", "alert"]; // loop poses played once while idle
const MOUTH_CYCLE = [1, 2, 1, 0];
const BLINK_CYCLE = [1, 2, 1]; // eye frames of one blink, a tick each
const ARMOR_SGR: Record<string, string> = { crimson: "91", obsidian: "95" }; // bright red, bright magenta
const PLAN_SGR = "96"; // bright cyan
const BORDER_PATCH = Symbol.for("pi-mascot:mode-border");
const PLAYER = join(homedir(), ".local/bin/pi-mascot-music");
const MUSIC = process.env.PI_MASCOT_MUSIC ??
	join(process.env.XDG_DATA_HOME ?? join(homedir(), ".local/share"), "pi-mascot", "music");
const SOCK = join(process.env.XDG_RUNTIME_DIR ?? `/run/user/${process.getuid?.() ?? 1000}`, "pi-mascot-music.sock");
const PREFS = join(process.env.XDG_STATE_HOME ?? join(homedir(), ".local/state"), "pi-mascot", "music.json");
const TYPED_MS = 4000; // you typed this recently: you're reading or writing, the bed plays
const REPLIED_MS = 20_000; // after a reply you read it
const INTENSITIES = ["lean", "normal", "full"];

type Prefs = { on: boolean; volume: number; intensity: string };

// One connection to the shared player, spawned when its socket is missing. State goes out on change
// (and whole on connect); a sting while disconnected is dropped: late would be off the beat.
function musicClient() {
	const session = `${process.pid}-${Math.random().toString(36).slice(2, 8)}`;
	const usable = existsSync(PLAYER) && existsSync(join(MUSIC, "music.json"));
	let sock: Socket | undefined;
	let ready = false;
	let wanted = false;
	let spawns = 0; // a player that keeps dying isn't restarted forever
	let retry: ReturnType<typeof setTimeout> | undefined;
	let state: Record<string, unknown> = {};
	const send = (msg: Record<string, unknown>) => {
		if (ready) sock!.write(`${JSON.stringify({ session, ...msg })}\n`);
	};
	const connect = (attempt: number) => {
		const s = createConnection(SOCK);
		sock = s;
		s.on("connect", () => { ready = true; send(state); });
		s.on("error", () => {}); // "close" follows
		s.on("close", () => {
			const lost = ready; // it was playing: the player died, start a new one
			if (sock === s) { sock = undefined; ready = false; }
			if (!wanted || sock) return;
			if ((lost || attempt === 0) && spawns < 5) {
				spawns++;
				spawn(PLAYER, [], { detached: true, stdio: "ignore" }).on("error", () => {}).unref();
			}
			if (lost || attempt < 20) retry = setTimeout(() => connect(lost ? 1 : attempt + 1), 150); // ~3 s for it to start
		});
	};
	return {
		usable,
		set(next: Record<string, unknown>) {
			const changed = Object.fromEntries(Object.entries(next).filter(([k, v]) => state[k] !== v));
			state = { ...state, ...next };
			if (Object.keys(changed).length) send(changed);
		},
		sting: (name: string) => send({ sting: name }),
		start() {
			if (!usable || wanted) return;
			wanted = true;
			connect(0);
		},
		stop() {
			wanted = false;
			clearTimeout(retry);
			sock?.end();
			sock = undefined;
			ready = false;
		},
	};
}

function loadPrefs(): Prefs | null {
	try {
		return { on: true, volume: 30, intensity: "normal", ...JSON.parse(readFileSync(PREFS, "utf8")) };
	} catch {
		return null; // first run
	}
}
function savePrefs(prefs: Prefs) {
	try {
		mkdirSync(dirname(PREFS), { recursive: true });
		writeFileSync(PREFS, `${JSON.stringify(prefs)}\n`);
	} catch {}
}

// Every editor (Pi's, and the ones other extensions wrap or subclass) draws through Editor's render,
// so the border is swapped there, whatever order the extensions load in. The patch outlives /reload,
// so it asks the latest load's mode check, kept in a global slot.
function patchEditorBorder(planning: () => boolean) {
	const slot = globalThis as unknown as Record<symbol, () => boolean>;
	slot[BORDER_PATCH] = planning;
	const proto = Editor.prototype as unknown as Record<string | symbol, unknown> & { render(width: number): string[] };
	if (proto[BORDER_PATCH]) return;
	proto[BORDER_PATCH] = true;
	const render = proto.render;
	proto.render = function (this: { borderColor: (s: string) => string; getText(): string }, width: number) {
		if (this.getText().startsWith("!")) return render.call(this, width);
		const own = this.borderColor;
		const sgr = slot[BORDER_PATCH]() ? PLAN_SGR : ARMOR_SGR[ARMOR] ?? ARMOR_SGR.crimson;
		this.borderColor = (s) => `\x1b[1;${sgr}m${s.replaceAll("─", "━")}\x1b[22;39m`;
		try {
			return render.call(this, width);
		} finally {
			this.borderColor = own;
		}
	};
}

type Pose = { frames: string[]; fps: number; loop: boolean; width: number; height: number; durations?: number[] };
type Frame = { data: string; widthPx: number; heightPx: number };

const TOOL_POSE: Record<string, string> = {
	read: "run", grep: "run", find: "run", ls: "run",
	bash: "dash",
	edit: "slash", write: "combo", apply_patch: "combo",
	web_search: "jump", webfetch: "jump", web_fetch: "jump", fetch: "jump",
	Agent: "crescent", agent: "crescent", subagent: "crescent", task: "crescent",
};
// how long a one-shot pose holds its last frame before the activity pose comes back
const HOLD_MS: Record<string, number> = { teleport: 0, ready: 0, hurt: 900, mad: 700, giga: 300, win: 2500 };

function load(): Map<string, { pose: Pose; frames: Frame[] }> | null {
	try {
		const manifest = JSON.parse(readFileSync(join(DIR, "poses.json"), "utf8")) as { scale?: number; poses: Record<string, Pose> };
		const scale = manifest.scale ?? 3; // the frames' PNGs are the sprite's pixels times this
		const poses = new Map<string, { pose: Pose; frames: Frame[] }>();
		for (const [name, pose] of Object.entries(manifest.poses)) {
			const frames = pose.frames.map((f) => ({
				data: readFileSync(join(DIR, "frames", f)).toString("base64"),
				widthPx: pose.width * scale,
				heightPx: pose.height * scale,
			}));
			poses.set(name, { pose, frames });
		}
		return poses.has("idle") ? poses : null;
	} catch {
		return null; // no frames imported yet: no mascot
	}
}

// frames[eye * mouth + mouth]: ANSI lines. cut[step - 1]: the rest frame's cells at that cut step's
// brightness, sliced to the visible columns while the portrait slides.
type Brief = { cols: number; rows: number; mouth: number; frames: string[][]; cut: string[][][] };

// Each frame's rows of hex pixels become half-block cells once, at load: two pixel rows per cell.
function loadBrief(): Brief | null {
	try {
		const data = JSON.parse(readFileSync(BRIEF, "utf8")) as { cols: number; mouth: number; palettes: Record<string, string[][]> };
		const pixels = data.palettes[ARMOR] ?? Object.values(data.palettes)[0];
		const rgb = (row: string, x: number, k: number) =>
			[0, 2, 4].map((i) => Math.round(Number.parseInt(row.slice(x * 6 + i, x * 6 + i + 2), 16) * k)).join(";");
		const cells = (rows: string[], k = 1) => {
			const lines: string[][] = [];
			for (let y = 0; y + 1 < rows.length; y += 2) {
				lines.push(Array.from({ length: data.cols }, (_, x) =>
					`\x1b[38;2;${rgb(rows[y], x, k)}m\x1b[48;2;${rgb(rows[y + 1], x, k)}m▀`));
			}
			return lines;
		};
		const frames = pixels.map((rows) => cells(rows).map((line) => line.join("") + "\x1b[0m"));
		const cut = Array.from({ length: CUT_STEPS - 1 }, (_, i) => cells(pixels[0], (i + 1) / CUT_STEPS));
		return { cols: data.cols, rows: frames[0].length, mouth: data.mouth, frames, cut };
	} catch {
		return null; // no briefing frames: plan mode keeps the sprite
	}
}

export default function mascot(pi: ExtensionAPI) {
	const poses = load();
	if (!poses) return;
	const brief = loadBrief();
	let previewBrief = false; // /mascot brief
	let tick = 0; // briefing ticks so far
	let blinkAt = 0; // tick the next blink starts on
	let cut = 0; // portrait presence: 0 the sprite, CUT_STEPS the full portrait, between it slides
	let cutting = false; // a cut step is scheduled
	let lastWidth = 0;
	let errors = 0; // tool failures in a row
	let fidget: ReturnType<typeof setTimeout> | undefined;

	let enabled = true;
	let activity = "idle"; // looping pose for what the model is doing now
	let moment: string | null = null; // one-shot pose playing over it
	let frame = 0;
	let timer: ReturnType<typeof setTimeout> | undefined;
	let requestRender: (() => void) | undefined;
	let running = 0; // tools executing now
	// one image id and one renderImage result per frame and width: Pi sends an image again only when
	// renderImage hands it a new transmission, so a reused result is placed from the terminal's cache
	const ids = new Map<string, number>();
	const images = new Map<string, ReturnType<typeof renderImage>>();
	const image = (name: string, i: number, maxWidth: number) => {
		const key = `${name}/${i}`;
		const sized = `${key}/${maxWidth}`;
		if (!images.has(sized)) {
			if (!ids.has(key)) ids.set(key, allocateImageId());
			const f = poses.get(name)!.frames[i];
			images.set(sized, renderImage(f.data, { widthPx: f.widthPx, heightPx: f.heightPx }, {
				maxHeightCells: ROWS, maxWidthCells: maxWidth, imageId: ids.get(key), moveCursor: false,
			}));
		}
		return images.get(sized);
	};

	const current = () => {
		const name = moment ?? activity;
		return poses.get(name) ?? poses.get("idle")!;
	};

	const planning = () => {
		const tools = pi.getActiveTools();
		return previewBrief || (tools.length > 0 && !tools.includes("edit") && !tools.includes("write"));
	};
	patchEditorBorder(planning);

	const music = musicClient();
	let prefs: Prefs = loadPrefs() ?? { on: true, volume: 30, intensity: "normal" };
	let working = false; // a run is in progress
	let streak = 0; // tools in this run: the blip climbs with them
	let typedAt = 0;
	let repliedAt = 0;
	let wasPlanning = false;
	let readCheck: ReturnType<typeof setTimeout> | undefined;
	let unlistenInput: (() => void) | undefined;
	// mode and reading from what the mascot already tracks; the client sends only what changed
	const syncMusic = () => {
		clearTimeout(readCheck);
		const now = Date.now();
		const ends = [typedAt + TYPED_MS, repliedAt + REPLIED_MS].filter((t) => t > now);
		if (ends.length) readCheck = setTimeout(syncMusic, Math.min(...ends) - now + 10);
		wasPlanning = planning();
		music.set({
			mode: wasPlanning ? "plan" : working ? "act" : "idle",
			reading: activity === "talk" || activity === "alert" || ends.length > 0,
			volume: prefs.on ? prefs.volume : 0,
			intensity: prefs.intensity,
		});
	};
	const startMusic = (ctx: ExtensionContext) => {
		if (!prefs.on || !music.usable || !ctx.hasUI || ctx.mode !== "tui") return;
		unlistenInput ??= ctx.ui.onTerminalInput((data) => {
			// printable text or backspace: you're typing (escape sequences are keys, mouse and reports)
			if (data === "\x7f" || /^[^\x00-\x1f\x7f]/.test(data)) {
				typedAt = Date.now();
				music.sting("type");
				syncMusic();
			}
			return undefined;
		});
		syncMusic();
		music.start();
	};
	const stopMusic = () => {
		unlistenInput?.();
		unlistenInput = undefined;
		clearTimeout(readCheck);
		music.stop();
	};
	const briefFits = () => !!brief && lastWidth >= BRIEF_MIN_WIDTH &&
		(process.stdout.rows ?? 0) >= brief.rows + BRIEF_ROOM && planning();
	const blinking = () => tick >= blinkAt && tick < blinkAt + BLINK_CYCLE.length;
	const portrait = (b: Brief, width: number): string[] => {
		if (cut < CUT_STEPS) {
			// slides in from the right edge: its left columns show first, brightening as they come
			const shown = Math.round(b.cols * (1 - (1 - cut / CUT_STEPS) ** 2));
			const pad = " ".repeat(Math.max(0, width - shown - MARGIN));
			return b.cut[cut - 1].map((line) => pad + line.slice(0, shown).join("") + "\x1b[0m");
		}
		const mouth = activity === "talk" ? MOUTH_CYCLE[tick % MOUTH_CYCLE.length] : 0;
		const eye = blinking() ? BLINK_CYCLE[tick - blinkAt] : 0;
		const pad = " ".repeat(Math.max(0, width - b.cols - MARGIN));
		return b.frames[eye * b.mouth + mouth].map((line) => pad + line);
	};
	const sprite = (width: number): string[] => {
		const name = poses.has(moment ?? activity) ? (moment ?? activity) : "idle";
		// he is about 4 columns per row wide: past that the width changes nothing, so it adds no cache entry
		const img = image(name, Math.min(frame, current().frames.length - 1), Math.max(1, Math.min(width - MARGIN, ROWS * 8)));
		if (!img) return [];
		const pad = " ".repeat(SIDE === "left" ? MARGIN : Math.max(0, width - img.columns - MARGIN));
		// one empty row under him, so his feet (and the dash's dust) clear the editor's border
		return [pad + img.sequence, ...Array.from({ length: img.rows }, () => "")];
	};

	// Left idle, he does something now and then: one timer every 25-50 s, nothing in between.
	const armFidget = () => {
		clearTimeout(fidget);
		if (!enabled || activity !== "idle") return;
		fidget = setTimeout(() => {
			if (activity === "idle" && !moment && cut === 0) play(FIDGETS[Math.floor(Math.random() * FIDGETS.length)]);
			armFidget();
		}, 25_000 + Math.random() * 25_000);
	};

	const schedule = () => {
		clearTimeout(timer);
		if (!enabled) return;
		cutting = false;
		const target = briefFits() ? CUT_STEPS : 0;
		if (cut !== target) {
			cutting = true;
			timer = setTimeout(() => {
				cut += Math.sign(target - cut);
				if (cut === 0) play("teleport"); // the briefing is over: he beams back in
				requestRender?.();
				schedule();
			}, CUT_MS);
			return;
		}
		if (cut > 0) {
			moment = null; // the portrait has no one-shot poses: back on the sprite, the activity shows
			// a tick at a time while the mouth moves or an eye blinks; otherwise asleep until the next blink
			const steps = activity === "talk" || blinking() ? 1 : Math.max(1, blinkAt - tick);
			timer = setTimeout(() => {
				tick += steps;
				if (tick >= blinkAt + BLINK_CYCLE.length) blinkAt = tick + 27 + Math.floor(Math.random() * 27); // next in 3-6 s
				requestRender?.();
				schedule();
			}, steps * BRIEF_TICK_MS);
			return;
		}
		const { pose, frames } = current();
		const last = frame >= frames.length - 1;
		let delay = pose.durations?.[frame] ?? 1000 / Math.max(1, pose.fps);
		if (moment && last && !pose.loop) delay = HOLD_MS[moment] ?? 800;
		timer = setTimeout(() => {
			if (moment && last) { // a moment plays once, even a looping pose's
				moment = null; // the moment is over: back to the activity
				frame = 0;
			} else {
				frame = last ? (current().pose.loop ? 0 : frame) : frame + 1;
			}
			requestRender?.();
			schedule();
		}, delay);
	};

	const setActivity = (name: string) => {
		if (!poses.has(name) || name === activity) return;
		activity = name;
		syncMusic();
		// a moment that has played out and only holds its last frame gives way to new work at once
		const held = moment && frame >= current().frames.length - 1;
		if (held) moment = null;
		if (!moment) frame = 0;
		armFidget();
		schedule();
		requestRender?.();
	};
	const play = (name: string) => {
		if (!poses.has(name)) return;
		moment = name;
		frame = 0;
		schedule();
		requestRender?.();
	};

	const show = (ctx: ExtensionContext) => {
		if (!ctx.hasUI || ctx.mode !== "tui" || !getCapabilities().images) return;
		ctx.ui.setWidget("mascot", (tui) => {
			requestRender = () => tui.requestRender();
			return {
				// Pi drops every image placement when an image row changes, so the sprite goes with the
				// portrait's first frame and no frame leaves a stale image behind
				render(width: number): string[] {
					lastWidth = width;
					if (planning() !== wasPlanning) syncMusic(); // plan mode toggled: no event says so, but Pi redraws
					// plan mode, the width or the height changed: start the cut toward the new state
					if (!cutting && cut !== (briefFits() ? CUT_STEPS : 0)) schedule();
					return brief && cut > 0 ? [...portrait(brief, width), ""] : sprite(width);
				},
				invalidate() {},
			};
		});
		armFidget();
		schedule();
	};
	const hide = (ctx: ExtensionContext) => {
		clearTimeout(timer);
		clearTimeout(fidget);
		cutting = false;
		ctx.ui.setWidget("mascot", undefined);
		requestRender = undefined;
	};

	pi.on("session_start", async (_event, ctx) => {
		activity = "idle"; moment = null; frame = 0; running = 0; errors = 0;
		if (enabled) show(ctx);
		play("teleport");
		working = false;
		if (!loadPrefs() && music.usable && ctx.hasUI && ctx.mode === "tui") {
			savePrefs(prefs);
			ctx.ui.notify("mascot: music on at 30% (/mascot music off, 0-100, lean, normal, full)", "info");
		}
		startMusic(ctx);
	});
	pi.on("session_shutdown", async (_event, ctx) => {
		hide(ctx);
		stopMusic();
	});

	pi.on("agent_start", async () => {
		running = 0;
		errors = 0;
		working = true;
		streak = 0;
		setActivity("think");
		play("ready");
		syncMusic();
	});
	pi.on("message_update", async (event) => {
		if (running > 0) return; // a tool's pose wins while it runs
		const type = (event as { assistantMessageEvent?: { type?: string } }).assistantMessageEvent?.type ?? "";
		if (type.startsWith("thinking")) setActivity("think");
		else if (type.startsWith("text")) setActivity("talk");
	});
	pi.on("tool_execution_start", async (event) => {
		running++;
		setActivity(TOOL_POSE[event.toolName] ?? "dive");
		music.sting(`tool${Math.min(streak++, 3)}`);
	});
	pi.on("tool_execution_end", async (event) => {
		running = Math.max(0, running - 1);
		errors = event.isError ? errors + 1 : 0;
		if (errors) play(errors >= 3 ? "mad" : "hurt");
		if (errors) music.sting("error");
		if (running === 0) setActivity("think");
	});
	pi.on("session_compact", async () => play("giga"));
	pi.on("ui_prompt_start", async () => setActivity("alert"));
	pi.on("ui_prompt_end", async () => setActivity("think"));
	pi.on("agent_settled", async (event) => {
		running = 0;
		// the victory is earned: a run that did work (used tools); a plain answer gets no fanfare
		if (event.aborted || streak > 0) music.sting(event.aborted ? "abort" : "win");
		working = false;
		repliedAt = Date.now();
		setActivity("idle");
		play(event.aborted ? "mad" : "win");
		syncMusic();
	});

	pi.registerShortcut("alt+m", {
		description: "Mascot fidget: a lick in the music's key and a move",
		handler: async () => {
			music.sting("lick");
			if (enabled && cut === 0) play(FIDGETS[Math.floor(Math.random() * FIDGETS.length)]);
		},
	});

	pi.registerCommand("mascot", {
		description: `Show or hide the mascot, preview a pose (${[...poses.keys()].join(", ")}, brief), or set its music: music [on|off|0-100|lean|normal|full]`,
		handler: async (args, ctx) => {
			const pose = String(args ?? "").trim();
			if (pose === "music" || pose.startsWith("music ")) {
				if (!music.usable) return ctx.ui.notify(`mascot: no music (needs ${PLAYER} and ${MUSIC}/music.json)`, "warning");
				const arg = pose.slice(5).trim();
				const volume = Number(arg);
				if (arg === "on" || arg === "off") prefs = { ...prefs, on: arg === "on" };
				else if (INTENSITIES.includes(arg)) prefs = { ...prefs, intensity: arg };
				else if (arg && Number.isInteger(volume) && volume >= 0 && volume <= 100) prefs = { ...prefs, on: true, volume };
				else if (arg) return ctx.ui.notify("mascot: /mascot music [on|off|0-100|lean|normal|full]", "warning");
				else prefs = { ...prefs, on: !prefs.on };
				savePrefs(prefs);
				if (prefs.on) startMusic(ctx);
				else stopMusic();
				syncMusic();
				return ctx.ui.notify(`mascot: music ${prefs.on ? `on, ${prefs.volume}%, ${prefs.intensity}` : "off"}`, "info");
			}
			if (pose === "brief") {
				if (!brief) return ctx.ui.notify(`mascot: no briefing frames in ${BRIEF}`, "warning");
				previewBrief = !previewBrief;
				if (!enabled) { enabled = true; show(ctx); }
				schedule();
				requestRender?.();
				return;
			}
			if (pose) {
				if (!poses.has(pose)) return ctx.ui.notify(`mascot: no pose ${pose}`, "warning");
				if (!enabled) { enabled = true; show(ctx); }
				if (poses.get(pose)!.pose.loop) setActivity(pose);
				else play(pose);
				return;
			}
			enabled = !enabled;
			if (enabled) show(ctx);
			else hide(ctx);
		},
	});
}
