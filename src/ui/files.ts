// Handing the player a file, and taking one back.

/** A saved office is a few thousand characters. Anything much bigger is something else. */
const BIGGEST = 1_000_000;

export function download(name: string, text: string): void {
  const link = document.createElement("a");
  link.href = URL.createObjectURL(new Blob([text], { type: "application/json" }));
  link.download = name;
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 60_000);
}

// Kept here because some browsers forget a picker that nothing holds on to.
let picker: HTMLInputElement | null = null;

/** The text of the file the player picks, or null if they change their mind. */
export function choose(): Promise<string | null> {
  return new Promise((resolve) => {
    const input = (picker = document.createElement("input"));
    const done = (text: string | null) => {
      if (picker === input) picker = null;
      resolve(text);
    };
    input.type = "file";
    input.accept = ".json,application/json";
    input.addEventListener("cancel", () => done(null));
    input.addEventListener("change", () => {
      const file = input.files?.[0];
      if (!file) return done(null);
      // An empty text is as good as an unreadable one.
      if (file.size > BIGGEST) return done("");
      file.text().then(done, () => done(""));
    });
    input.click();
  });
}
