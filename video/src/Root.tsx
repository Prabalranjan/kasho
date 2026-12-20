import { Composition, delayRender, continueRender } from "remotion";
import { KashoLaunch } from "./KashoLaunch";
import { fontsReady } from "./parts";

const handle = delayRender("Loading Inter");
fontsReady.then(() => continueRender(handle));

// 12 scenes (3 + 3.5 + 5 + 6 + 5.5 + 5 + 4.5 + 5.5 + 5.5 + 4 + 4 + 4.5 = 56 s)
// minus 11 fades of 12 frames.
export const RemotionRoot: React.FC = () => {
  return (
    <Composition
      id="KashoLaunch"
      component={KashoLaunch}
      durationInFrames={1680 - 11 * 12}
      fps={30}
      width={1080}
      height={1920}
    />
  );
};
