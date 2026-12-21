// Kasho launch video voice-over with Kokoro (local; models from the AI Video project).
import { pathToFileURL } from "node:url";
import path from "node:path";
import { fileURLToPath } from "node:url";
// KOKORO_HOME: a folder with kokoro-js installed and its models cached.
const P = process.env.KOKORO_HOME;
if (!P) throw new Error("Set KOKORO_HOME to the folder with kokoro-js and its models.");
const OUT = path.join(path.dirname(fileURLToPath(import.meta.url)), "../public/audio/vo");
const tf = await import(pathToFileURL(path.join(P, "node_modules/kokoro-js/node_modules/@huggingface/transformers/dist/transformers.node.mjs")).href);
tf.env.cacheDir = path.join(P, ".models/hf");
tf.env.allowLocalModels = true;
const { KokoroTTS } = await import(pathToFileURL(path.join(P, "node_modules/kokoro-js/dist/kokoro.js")).href);
const tts = await KokoroTTS.from_pretrained("onnx-community/Kokoro-82M-v1.0-ONNX", { dtype: "fp32", device: "cpu" });
const voice = process.argv[2] || "af_heart";
const lines = {
  s01: "Every month, the same question.",
  s02: "How much can I spend today?",
  s03: "Kasho reads your bank alerts. You don't type a thing.",
  s04: "Money comes in? Kasho checks with you, and your day grows.",
  s05: "Spend more, and the tank tells you. Kindly.",
  s06: "Every day gets its own number.",
  s07: "A companion, not a spreadsheet.",
  s08: "See exactly where your money goes.",
  s09: "Bills, savings, your Goa trip. Every rupee has a job.",
  s10: "Your month, in plain words.",
  s11: "Your data stays on your phone. No bank login.",
  s12: "Kasho. Know what's safe to spend.",
};
const only = process.argv[3];
for (const [k, text] of Object.entries(lines)) {
  if (only && k !== only) continue;
  const said = text.replaceAll("Kasho", "Cash-oh");
  const audio = await tts.generate(said, { voice, speed: 0.95 });
  await audio.save(path.join(OUT, `${k}.wav`));
  console.log(k, (audio.audio.length / audio.sampling_rate).toFixed(2) + "s");
}
