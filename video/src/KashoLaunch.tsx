import { Audio } from "@remotion/media";
import { linearTiming, TransitionSeries } from "@remotion/transitions";
import { fade } from "@remotion/transitions/fade";
import React from "react";
import { AbsoluteFill, Easing, interpolate, Sequence, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { AlertShot, Backdrop, Caption, Clip, glow, ink, muted, Phone, Still } from "./parts";

// Launch video draft v1 (backlog L-01). Footage: Kasho Demo, synthetic
// persona "Riya" (docs/launch-video/shot-list.md). Times are seconds in the
// 30 fps working copies in public/clips.

const s = (seconds: number, fps: number) => Math.round(seconds * fps);

const Title: React.FC<{ text: string }> = ({ text }) => {
  const frame = useCurrentFrame();
  const a = interpolate(frame, [6, 34], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
    easing: Easing.bezier(0.16, 1, 0.3, 1),
  });
  return (
    <AbsoluteFill style={{ alignItems: "center", justifyContent: "center", padding: 90 }}>
      <div
        style={{
          fontFamily: "InterDisplay",
          fontWeight: 300,
          fontSize: 96,
          lineHeight: 1.1,
          letterSpacing: -2,
          color: ink,
          textAlign: "center",
          opacity: a,
          translate: `0px ${(1 - a) * 20}px`,
        }}
      >
        {text}
      </div>
    </AbsoluteFill>
  );
};

const EndCard: React.FC = () => {
  const frame = useCurrentFrame();
  const ease = Easing.bezier(0.16, 1, 0.3, 1);
  const a = interpolate(frame, [6, 36], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: ease });
  const b = interpolate(frame, [26, 56], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: ease });
  return (
    <AbsoluteFill style={{ alignItems: "center", justifyContent: "center" }}>
      <div
        style={{
          fontFamily: "InterDisplay",
          fontWeight: 500,
          fontSize: 190,
          letterSpacing: -6,
          color: ink,
          opacity: a,
          scale: String(interpolate(a, [0, 1], [0.96, 1])),
        }}
      >
        Kasho
      </div>
      <div style={{ marginTop: 10, fontFamily: "Inter", fontSize: 50, color: ink, opacity: b }}>
        Know what’s safe to spend.
      </div>
      <div style={{ marginTop: 70, fontFamily: "Inter", fontSize: 38, color: muted, opacity: b }}>
        Coming soon on Google Play
      </div>
    </AbsoluteFill>
  );
};

export const KashoLaunch: React.FC = () => {
  const { fps } = useVideoConfig();
  const t = linearTiming({ durationInFrames: 12 });
  return (
    <AbsoluteFill style={{ backgroundColor: "#07080A" }}>
      <TransitionSeries name="Scenes">
        <TransitionSeries.Sequence name="1 Question" durationInFrames={3 * fps}>
          <Backdrop color={glow.calm} />
          <Title text="Every month, the same question." />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={t} />

        <TransitionSeries.Sequence name="2 Opening" durationInFrames={3.5 * fps}>
          <Backdrop color={glow.green} />
          <Caption title="How much can I spend today?" />
          <Phone>
            <Still src="clips/c08.mp4" at={s(12.4, fps)} />
          </Phone>
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={t} />

        <TransitionSeries.Sequence name="3 Read by itself" durationInFrames={5 * fps}>
          <Backdrop color={glow.olive} />
          <Caption title="Kasho reads your bank alerts." sub="You don’t type a thing." />
          <Phone>
            <AlertShot
              src="clips/c09.mp4"
              at={s(11.6, fps)}
              stillFrames={s(1.3, fps)}
              playFrames={s(3.7, fps)}
              title="HDFCBK"
              lines={["Sent Rs.420.00", "From HDFC Bank A/C *1234", "To SWIGGY"]}
            />
          </Phone>
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={t} />

        <TransitionSeries.Sequence name="4 Money in, refill" durationInFrames={6 * fps}>
          <Backdrop color={glow.green} />
          <Caption title="Money in?" sub="Kasho checks with you, then your day grows." />
          <Phone>
            <Clip src="clips/c10.mp4" trimBefore={s(15.0, fps)} />
          </Phone>
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={t} />

        <TransitionSeries.Sequence name="5 The tank tells you" durationInFrames={5.5 * fps}>
          <Backdrop color={glow.red} />
          <Caption title="Spend more, and the tank tells you." sub="Kindly. Never a scolding." />
          <Phone>
            <Sequence name="Getting low" durationInFrames={s(2.6, fps)}>
              <AlertShot
                src="clips/c11.mp4"
                at={s(10.3, fps)}
                stillFrames={s(0.7, fps)}
                playFrames={s(1.9, fps)}
                title="HDFCBK"
                lines={["Sent Rs.300.00", "From HDFC Bank A/C *1234", "To ZEPTO"]}
              />
            </Sequence>
            <Sequence name="Over the limit" from={s(2.6, fps)} durationInFrames={s(2.9, fps)}>
              <AlertShot
                src="clips/c12.mp4"
                at={s(8.4, fps)}
                stillFrames={s(0.7, fps)}
                playFrames={s(2.2, fps)}
                title="HDFCBK"
                lines={["Sent Rs.500.00", "From HDFC Bank A/C *1234", "To UBER"]}
              />
            </Sequence>
          </Phone>
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={t} />

        <TransitionSeries.Sequence name="6 Every day" durationInFrames={5 * fps}>
          <Backdrop color={glow.olive} />
          <Caption title="Every day has its own number." />
          <Phone>
            <Clip src="clips/c13.mp4" trimBefore={s(12.6, fps)} playbackRate={1.6} />
          </Phone>
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={t} />

        <TransitionSeries.Sequence name="7 Companion" durationInFrames={4.5 * fps}>
          <Backdrop color={glow.amber} />
          <Caption title="A companion, not a spreadsheet." sub="Every good day counts." />
          <Phone zoom={{ scale: 1.22, y: 0.62 }}>
            <Clip src="clips/c16.mp4" trimBefore={s(0.2, fps)} />
          </Phone>
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={t} />

        <TransitionSeries.Sequence name="8 Categories" durationInFrames={5.5 * fps}>
          <Backdrop color={glow.calm} />
          <Caption title="See where it goes." sub="Food, travel, groceries, sorted for you." />
          <Phone>
            <Sequence name="By category" durationInFrames={s(3, fps)}>
              <Clip src="clips/c15.mp4" trimBefore={s(13.2, fps)} />
            </Sequence>
            <Sequence name="Every payment" from={s(3, fps)} durationInFrames={s(2.5, fps)}>
              <Clip src="clips/c15.mp4" trimBefore={s(19.3, fps)} />
            </Sequence>
          </Phone>
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={t} />

        <TransitionSeries.Sequence name="9 Every rupee has a job" durationInFrames={5.5 * fps}>
          <Backdrop color={glow.green} />
          <Caption title="Bills, savings, your Goa trip." sub="Every rupee has a job." />
          <Phone>
            <Sequence name="How today's number works" durationInFrames={s(1.8, fps)}>
              <Clip src="clips/c16.mp4" trimBefore={s(4.7, fps)} />
            </Sequence>
            <Sequence name="Goals" from={s(1.8, fps)} durationInFrames={s(3.7, fps)}>
              <Clip src="clips/c17.mp4" trimBefore={s(7.0, fps)} />
            </Sequence>
          </Phone>
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={t} />

        <TransitionSeries.Sequence name="10 Month in review" durationInFrames={4 * fps}>
          <Backdrop color={glow.calm} />
          <Caption title="Your month, in plain words." />
          <Phone>
            <Clip src="clips/c18.mp4" trimBefore={s(4.0, fps)} playbackRate={1.2} />
          </Phone>
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={t} />

        <TransitionSeries.Sequence name="11 Private" durationInFrames={4 * fps}>
          <Backdrop color={glow.calm} />
          <Caption title="Your data stays on your phone." sub="No bank login. Lock it with your fingerprint." />
          <Phone>
            <Still src="clips/c20.mp4" at={s(12.2, fps)} />
          </Phone>
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={t} />

        <TransitionSeries.Sequence name="12 Kasho" durationInFrames={4.5 * fps}>
          <Backdrop color={glow.green} />
          <EndCard />
        </TransitionSeries.Sequence>
      </TransitionSeries>

      {/* Sound (v2): voice-over (Kokoro "af_heart", local), an original
          ambient bed and small cues made for this video. Frames are on the
          full video's clock; scene starts: 0, 78, 171, 309, 477, 630, 768,
          891, 1044, 1197, 1305, 1413. */}
      <Audio name="Music" src={staticFile("audio/music.wav")} volume={0.42} />

      <Sequence name="Voice 1" from={12}><Audio src={staticFile("audio/vo/s01.wav")} /></Sequence>
      <Sequence name="Voice 2" from={90}><Audio src={staticFile("audio/vo/s02.wav")} /></Sequence>
      <Sequence name="Voice 3" from={186}><Audio src={staticFile("audio/vo/s03.wav")} /></Sequence>
      <Sequence name="Voice 4" from={318}><Audio src={staticFile("audio/vo/s04.wav")} /></Sequence>
      <Sequence name="Voice 5" from={490}><Audio src={staticFile("audio/vo/s05.wav")} /></Sequence>
      <Sequence name="Voice 6" from={642}><Audio src={staticFile("audio/vo/s06.wav")} /></Sequence>
      <Sequence name="Voice 7" from={780}><Audio src={staticFile("audio/vo/s07.wav")} /></Sequence>
      <Sequence name="Voice 8" from={903}><Audio src={staticFile("audio/vo/s08.wav")} /></Sequence>
      <Sequence name="Voice 9" from={1054}><Audio src={staticFile("audio/vo/s09.wav")} /></Sequence>
      <Sequence name="Voice 10" from={1207}><Audio src={staticFile("audio/vo/s10.wav")} /></Sequence>
      <Sequence name="Voice 11" from={1309}><Audio src={staticFile("audio/vo/s11.wav")} /></Sequence>
      <Sequence name="Voice 12" from={1428}><Audio src={staticFile("audio/vo/s12.wav")} /></Sequence>

      <Sequence name="Whoosh 2" from={74} durationInFrames={21}><Audio src={staticFile("audio/whoosh.wav")} volume={0.5} /></Sequence>
      <Sequence name="Whoosh 4" from={305} durationInFrames={21}><Audio src={staticFile("audio/whoosh.wav")} volume={0.5} /></Sequence>
      <Sequence name="Whoosh 6" from={626} durationInFrames={21}><Audio src={staticFile("audio/whoosh.wav")} volume={0.5} /></Sequence>
      <Sequence name="Whoosh 8" from={887} durationInFrames={21}><Audio src={staticFile("audio/whoosh.wav")} volume={0.5} /></Sequence>
      <Sequence name="Whoosh 10" from={1193} durationInFrames={21}><Audio src={staticFile("audio/whoosh.wav")} volume={0.5} /></Sequence>

      <Sequence name="Chime: SWIGGY alert" from={176} durationInFrames={30}>
        <Audio src={staticFile("audio/ping.wav")} volume={0.75} />
      </Sequence>
      <Sequence name="Sparkle: refill" from={390} durationInFrames={54}>
        <Audio src={staticFile("audio/refill.wav")} volume={0.8} />
      </Sequence>
      <Sequence name="Chime: ZEPTO alert" from={482} durationInFrames={30}>
        <Audio src={staticFile("audio/ping.wav")} volume={0.65} />
      </Sequence>
      <Sequence name="Chime: UBER alert" from={560} durationInFrames={30}>
        <Audio src={staticFile("audio/ping.wav")} volume={0.65} />
      </Sequence>
      <Sequence name="Logo bloom" from={1416} durationInFrames={120}>
        <Audio src={staticFile("audio/bloom.wav")} volume={0.7} />
      </Sequence>
    </AbsoluteFill>
  );
};
