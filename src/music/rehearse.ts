// Works out every sample on a thread of its own, so the office never stutters.

import { ENOUGH, VOICES, type VoiceName } from "./voices.ts";

export interface Learned {
  voice: VoiceName;
  note: number;
  data: Float32Array<ArrayBuffer>;
}

/** A sample, or word that there are now enough of them to start. */
export type Rehearsed = Learned | "enough" | "done";

const send = (message: Rehearsed): void =>
  postMessage(message, typeof message === "string" ? {} : { transfer: [message.data.buffer] });

for (const voice of Object.keys(VOICES) as VoiceName[]) {
  for (const note of VOICES[voice].notes) send({ voice, note, data: VOICES[voice].render(note) });
  if (voice === ENOUGH) send("enough");
}
send("done");
