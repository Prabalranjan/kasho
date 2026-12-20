import { Video } from "@remotion/media";
import { loadFont } from "@remotion/fonts";
import React from "react";
import {
  AbsoluteFill,
  Easing,
  Freeze,
  interpolate,
  Sequence,
  spring,
  staticFile,
  useCurrentFrame,
  useVideoConfig,
} from "remotion";

// Inter is the app's own typeface (bundled with Kasho, SIL OFL).
export const fontsReady = Promise.all([
  loadFont({ family: "Inter", url: staticFile("fonts/Inter-Regular.ttf"), weight: "400" }),
  loadFont({ family: "Inter", url: staticFile("fonts/Inter-SemiBold.ttf"), weight: "600" }),
  loadFont({ family: "InterDisplay", url: staticFile("fonts/InterDisplay-Light.ttf"), weight: "300" }),
  loadFont({ family: "InterDisplay", url: staticFile("fonts/InterDisplay-Medium.ttf"), weight: "500" }),
]);

export const ink = "#F4F2EE";
export const muted = "rgba(244,242,238,0.62)";

/** Tank colours as the app shows them, used for the background glow. */
export const glow = {
  green: "rgba(96,140,110,0.55)",
  olive: "rgba(140,132,80,0.5)",
  amber: "rgba(170,120,60,0.5)",
  red: "rgba(170,90,80,0.5)",
  calm: "rgba(90,110,140,0.45)",
};

/** Deep background with one soft light behind the phone. */
export const Backdrop: React.FC<{ color: string }> = ({ color }) => {
  const frame = useCurrentFrame();
  const drift = interpolate(frame, [0, 300], [0, 40]);
  return (
    <AbsoluteFill style={{ backgroundColor: "#07080A" }}>
      <AbsoluteFill
        style={{
          background: `radial-gradient(ellipse 70% 45% at 50% ${66 + drift / 20}%, ${color} 0%, rgba(7,8,10,0) 70%)`,
        }}
      />
    </AbsoluteFill>
  );
};

/** Headline and an optional line under it, rising in softly. */
export const Caption: React.FC<{ title: string; sub?: string; top?: number }> = ({
  title,
  sub,
  top = 200,
}) => {
  const frame = useCurrentFrame();
  const ease = Easing.bezier(0.16, 1, 0.3, 1);
  const a = interpolate(frame, [4, 26], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: ease });
  const b = interpolate(frame, [14, 36], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing: ease });
  return (
    <div style={{ position: "absolute", top, left: 90, right: 90, textAlign: "center" }}>
      <div
        style={{
          fontFamily: "InterDisplay",
          fontWeight: 500,
          fontSize: 84,
          lineHeight: 1.08,
          letterSpacing: -1.5,
          color: ink,
          opacity: a,
          translate: `0px ${(1 - a) * 24}px`,
        }}
      >
        {title}
      </div>
      {sub ? (
        <div
          style={{
            marginTop: 26,
            fontFamily: "Inter",
            fontWeight: 400,
            fontSize: 44,
            lineHeight: 1.25,
            color: muted,
            opacity: b,
            translate: `0px ${(1 - b) * 18}px`,
          }}
        >
          {sub}
        </div>
      ) : null}
    </div>
  );
};

// Phone screen footage: 1080×2220 (status bar cropped off).
const SRC_W = 1080;
const SRC_H = 2220;
export const PHONE_H = 1160;
export const PHONE_W = Math.round((PHONE_H * SRC_W) / SRC_H);
export const PHONE_TOP = 640;

/** The phone: a floating rounded screen that rises in. */
export const Phone: React.FC<{ children: React.ReactNode; zoom?: { scale: number; y: number } }> = ({
  children,
  zoom,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const rise = spring({ frame, fps, config: { damping: 200 }, durationInFrames: 24 });
  return (
    <div
      style={{
        position: "absolute",
        top: PHONE_TOP,
        left: (1080 - PHONE_W) / 2,
        width: PHONE_W,
        height: PHONE_H,
        borderRadius: 58,
        overflow: "hidden",
        backgroundColor: "#000",
        boxShadow: "0 40px 120px rgba(0,0,0,0.65), 0 0 0 2px rgba(255,255,255,0.10)",
        translate: `0px ${(1 - rise) * 40}px`,
        opacity: interpolate(rise, [0, 1], [0.4, 1]),
      }}
    >
      <div
        style={{
          position: "absolute",
          inset: 0,
          scale: zoom ? String(zoom.scale) : "1",
          transformOrigin: zoom ? `50% ${zoom.y * 100}%` : "50% 50%",
        }}
      >
        {children}
      </div>
    </div>
  );
};

/** One stretch of a clip, filling the phone screen. */
export const Clip: React.FC<{ src: string; trimBefore: number; playbackRate?: number }> = ({
  src,
  trimBefore,
  playbackRate,
}) => (
  <Video
    src={staticFile(src)}
    trimBefore={trimBefore}
    playbackRate={playbackRate}
    muted
    // Slightly enlarged: hides the phone's edge lighting at the borders.
    style={{ width: "100%", height: "100%", objectFit: "cover", scale: "1.04" }}
  />
);

/** A still frame of a clip (the moment before an alert lands). */
export const Still: React.FC<{ src: string; at: number }> = ({ src, at }) => (
  <Freeze frame={0}>
    <Clip src={src} trimBefore={at} />
  </Freeze>
);

/**
 * A bank SMS dropping in at the top of the screen, as the phone shows it.
 * Redrawn from the real notification of the filmed demo (invented text).
 */
export const Banner: React.FC<{ title: string; lines: string[]; holdFrames: number }> = ({
  title,
  lines,
  holdFrames,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const inP = spring({ frame, fps, config: { damping: 18, stiffness: 140 } });
  const outP = interpolate(frame, [holdFrames, holdFrames + 10], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  const y = interpolate(inP, [0, 1], [-170, 22]) - outP * 200;
  return (
    <div
      style={{
        position: "absolute",
        top: 0,
        left: 18,
        right: 18,
        translate: `0px ${y}px`,
        opacity: 1 - outP,
        borderRadius: 34,
        padding: "22px 24px",
        display: "flex",
        gap: 18,
        alignItems: "flex-start",
        backgroundColor: "rgba(32,33,38,0.96)",
        boxShadow: "0 18px 40px rgba(0,0,0,0.5)",
        fontFamily: "Inter",
      }}
    >
      <div
        style={{
          width: 58,
          height: 58,
          borderRadius: 18,
          flexShrink: 0,
          background: "linear-gradient(160deg,#4C8DF6,#2F6BE0)",
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
        }}
      >
        <div style={{ width: 30, height: 22, borderRadius: 5, backgroundColor: "#fff" }} />
      </div>
      <div style={{ minWidth: 0 }}>
        <div style={{ fontSize: 25, fontWeight: 600, color: ink }}>
          {title} <span style={{ fontWeight: 400, color: muted, fontSize: 21 }}>· now</span>
        </div>
        {lines.map((l) => (
          <div key={l} style={{ fontSize: 22, lineHeight: 1.3, color: "rgba(244,242,238,0.86)" }}>
            {l}
          </div>
        ))}
      </div>
    </div>
  );
};

/** A still moment, then the alert lands and the app moves. */
export const AlertShot: React.FC<{
  src: string;
  at: number;
  stillFrames: number;
  playFrames: number;
  title: string;
  lines: string[];
}> = ({ src, at, stillFrames, playFrames, title, lines }) => (
  <>
    <Sequence name="Before the alert" durationInFrames={stillFrames}>
      <Still src={src} at={at} />
    </Sequence>
    <Sequence name="App updates" from={stillFrames} durationInFrames={playFrames}>
      <Clip src={src} trimBefore={at} />
    </Sequence>
    <Sequence name="Bank SMS" from={2} durationInFrames={stillFrames + 22}>
      <Banner title={title} lines={lines} holdFrames={stillFrames + 6} />
    </Sequence>
  </>
);
