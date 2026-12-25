// Filled in by vite.config.ts.

/** The one in package.json. */
declare const __VERSION__: string;
/** The models. The server sends them compressed, so only the build knows how big they are.
 *  The mark goes in their address: a browser may keep an old file for a while after an update. */
declare const __KIT__: { bytes: number; mark: string };
