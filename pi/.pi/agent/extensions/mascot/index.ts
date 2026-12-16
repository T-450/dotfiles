// mascot: a sprite above Pi's editor (left end; PI_MASCOT_SIDE=right for the right) that acts out
// what the model is doing. The frames come from `pi-mascot-import SHEET` (Mega Man X5's Zero sheet;
// ~/.local/share/pi-mascot/zero: frames/*.png and poses.json); they stay on this machine. Every
// frame shares one canvas, so he keeps his size and spot from pose to pose. Drawn with the Kitty
// graphics protocol (Ghostty): one image id, each frame replaces the last in place. Terminals
// without image support get no widget.
//
// Activity poses loop while the model does something: idle (waiting for you), think (thinking),
// talk (writing a reply: he walks), alert (a dialog waits for you: he charges his buster), and one
// per tool (read/search dash, bash W-Shredder, edit slashes, write combos, web jumps, subagents
// spin-slash, anything else the ice dive). Moments play once and then hold their last frame:
// teleport (Pi starts: he beams in), ready (a run starts), hurt (a tool failed), mad (a run was
// aborted: shocked to one knee), giga (the context was compacted), win (a run finished).
// `/mascot` toggles it; `/mascot POSE` previews one (`/mascot win`).
//
// Briefing: while Pi plans (its active tools have neither edit nor write: pi-plan's read-only mode),
// a darkened close-up portrait replaces the sprite at the right end, drawn in truecolor half-blocks
// (plain text: no image protocol). Its mouth moves while the model writes and it blinks now and
// then. Frames: PI_MASCOT_BRIEF (default ~/Projects/ascii-motion-projects/zero-brief/brief.json,
// made by that project's build.py); PI_MASCOT_ARMOR picks the palette (crimson, obsidian).
// `/mascot brief` previews it outside plan mode.
//
// Mode border: the input editor's border turns heavy (━) in a bright terminal color from his armor,
// so the mode reads at a glance: cyan (the helmet gem) while planning, the armor color (crimson
// red, obsidian magenta) otherwise. Bright ANSI colors, so the terminal's palette sets the shade.
// Bash mode (`!`) keeps Pi's own border.
import { readFileSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";
import { allocateImageId, deleteKittyImage, Editor, getCapabilities, renderImage } from "@earendil-works/pi-tui";

const DIR = process.env.PI_MASCOT_DIR ??
	join(process.env.XDG_DATA_HOME ?? join(homedir(), ".local/share"), "pi-mascot", "zero");
const ROWS = Number(process.env.PI_MASCOT_ROWS) || 6; // terminal rows the sprite stands in
const SIDE = process.env.PI_MASCOT_SIDE === "right" ? "right" : "left"; // he faces right: on the left he looks in
const MARGIN = 2; // columns between the sprite and its edge
const BRIEF = process.env.PI_MASCOT_BRIEF ?? join(homedir(), "Projects/ascii-motion-projects/zero-brief/brief.json");
const ARMOR = process.env.PI_MASCOT_ARMOR ?? "crimson";
const BRIEF_MIN_WIDTH = 100; // narrower terminals keep the sprite: the portrait would crowd the text
const BRIEF_TICK_MS = 110; // mouth frame time while talking
const MOUTH_CYCLE = [1, 2, 1, 0];
const BLINK_CYCLE = [1, 2, 1]; // eye frames of one blink, a tick each
const ARMOR_SGR: Record<string, string> = { crimson: "91", obsidian: "95" }; // bright red, bright magenta
const PLAN_SGR = "96"; // bright cyan
const BORDER_PATCH = Symbol.for("pi-mascot:mode-border");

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

type Brief = { cols: number; mouth: number; frames: string[][] }; // frames[eye * mouth + mouth]: ANSI lines

// Each frame's rows of hex pixels become half-block lines once, at load: two pixel rows per cell.
function loadBrief(): Brief | null {
	try {
		const data = JSON.parse(readFileSync(BRIEF, "utf8")) as { cols: number; mouth: number; palettes: Record<string, string[][]> };
		const pixels = data.palettes[ARMOR] ?? Object.values(data.palettes)[0];
		const rgb = (row: string, x: number) =>
			[0, 2, 4].map((i) => Number.parseInt(row.slice(x * 6 + i, x * 6 + i + 2), 16)).join(";");
		const frames = pixels.map((rows) => {
			const lines: string[] = [];
			for (let y = 0; y + 1 < rows.length; y += 2) {
				let line = "";
				for (let x = 0; x < data.cols; x++) line += `\x1b[38;2;${rgb(rows[y], x)}m\x1b[48;2;${rgb(rows[y + 1], x)}m▀`;
				lines.push(line + "\x1b[0m");
			}
			return lines;
		});
		return { cols: data.cols, mouth: data.mouth, frames };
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
	let briefShown = false; // the last render drew the portrait (the sprite's image is gone)

	let enabled = true;
	let activity = "idle"; // looping pose for what the model is doing now
	let moment: string | null = null; // one-shot pose playing over it
	let frame = 0;
	let timer: ReturnType<typeof setTimeout> | undefined;
	let requestRender: (() => void) | undefined;
	let running = 0; // tools executing now
	const imageId = allocateImageId();

	const current = () => {
		const name = moment ?? activity;
		return poses.get(name) ?? poses.get("idle")!;
	};

	const planning = () => {
		const tools = pi.getActiveTools();
		return previewBrief || (tools.length > 0 && !tools.includes("edit") && !tools.includes("write"));
	};
	patchEditorBorder(planning);
	const briefLines = (width: number): string[] | null => {
		if (!brief || width < BRIEF_MIN_WIDTH || !planning()) return null;
		const mouth = activity === "talk" ? MOUTH_CYCLE[tick % MOUTH_CYCLE.length] : 0;
		const since = tick - blinkAt;
		const eye = since >= 0 && since < BLINK_CYCLE.length ? BLINK_CYCLE[since] : 0;
		const pad = " ".repeat(Math.max(0, width - brief.cols - MARGIN));
		return brief.frames[eye * brief.mouth + mouth].map((line) => pad + line);
	};

	const schedule = () => {
		clearTimeout(timer);
		if (!enabled) return;
		if (brief && planning()) {
			moment = null; // the portrait has no one-shot poses: back on the sprite, the activity shows
			timer = setTimeout(() => {
				tick++;
				if (tick >= blinkAt + BLINK_CYCLE.length) blinkAt = tick + 27 + Math.floor(Math.random() * 27); // next in 3-6 s
				requestRender?.();
				schedule();
			}, BRIEF_TICK_MS);
			return;
		}
		const { pose, frames } = current();
		const last = frame >= frames.length - 1;
		let delay = pose.durations?.[frame] ?? 1000 / Math.max(1, pose.fps);
		if (moment && last && !pose.loop) delay = HOLD_MS[moment] ?? 800;
		timer = setTimeout(() => {
			if (moment && last && !current().pose.loop) {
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
		// a moment that has played out and only holds its last frame gives way to new work at once
		const held = moment && frame >= current().frames.length - 1 && !current().pose.loop;
		if (held) moment = null;
		if (!moment) frame = 0;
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
				render(width: number): string[] {
					const portrait = briefLines(width);
					if (portrait) {
						// the sprite's image would stay on screen under the text lines: remove it
						if (!briefShown && getCapabilities().images === "kitty") process.stdout.write(deleteKittyImage(imageId));
						briefShown = true;
						return [...portrait, ""];
					}
					briefShown = false;
					const { frames } = current();
					const f = frames[Math.min(frame, frames.length - 1)];
					const img = renderImage(f.data, { widthPx: f.widthPx, heightPx: f.heightPx }, {
						maxHeightCells: ROWS, maxWidthCells: Math.max(1, width - MARGIN), imageId, moveCursor: false,
					});
					if (!img) return [];
					const pad = " ".repeat(SIDE === "left" ? MARGIN : Math.max(0, width - img.columns - MARGIN));
					// one empty row under him, so his feet (and the dash's dust) clear the editor's border
					return [pad + img.sequence, ...Array.from({ length: img.rows }, () => "")];
				},
				invalidate() {},
			};
		});
		schedule();
	};
	const hide = (ctx: ExtensionContext) => {
		clearTimeout(timer);
		ctx.ui.setWidget("mascot", undefined);
		if (getCapabilities().images === "kitty") process.stdout.write(deleteKittyImage(imageId));
		requestRender = undefined;
	};

	pi.on("session_start", async (_event, ctx) => {
		activity = "idle"; moment = null; frame = 0; running = 0;
		if (enabled) show(ctx);
		play("teleport");
	});
	pi.on("session_shutdown", async (_event, ctx) => hide(ctx));

	pi.on("agent_start", async () => {
		running = 0;
		setActivity("think");
		play("ready");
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
	});
	pi.on("tool_execution_end", async (event) => {
		running = Math.max(0, running - 1);
		if (event.isError) play("hurt");
		if (running === 0) setActivity("think");
	});
	pi.on("session_compact", async () => play("giga"));
	pi.on("ui_prompt_start", async () => setActivity("alert"));
	pi.on("ui_prompt_end", async () => setActivity("think"));
	pi.on("agent_settled", async (event) => {
		running = 0;
		setActivity("idle");
		play(event.aborted ? "mad" : "win");
	});

	pi.registerCommand("mascot", {
		description: `Show or hide the mascot, or preview a pose: ${[...poses.keys()].join(", ")}, brief`,
		handler: async (args, ctx) => {
			const pose = String(args ?? "").trim();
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
