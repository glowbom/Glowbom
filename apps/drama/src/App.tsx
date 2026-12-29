import { useEffect, useRef, useState, type CSSProperties, type ReactNode } from "react";
import { ChevronLeft, ChevronRight, Clapperboard, Film, Pause, Play, RotateCcw, Tv, X } from "lucide-react";
import { storyStill, type Config } from "./config";
import type { Media } from "./archive";
import poster from "./coast.webp";
import table from "./table.webp";
import chair from "./chair.webp";
import pier from "./pier.webp";
import "./styles.css";

type Props = {
  config: Config; media: Media; customize: ReactNode; tools: ReactNode;
  versionId: string; preview: boolean; suspended: boolean;
};
type Position = { episode: number; scene: number; elapsed: number };

function resume(key: string, config: Config): Position {
  try {
    const pos = JSON.parse(localStorage.getItem(key) || "null");
    if (Number.isInteger(pos?.episode) && Number.isInteger(pos.scene) &&
        config.episodes[pos.episode]?.scenes[pos.scene] && Number.isFinite(pos.elapsed) && pos.elapsed >= 0) return pos;
  } catch { /* Playback also works without storage. */ }
  return { episode: 0, scene: 0, elapsed: 0 };
}

function useURL(blob?: Blob) {
  const [file, setFile] = useState<{blob: Blob; url: string}>();
  useEffect(() => {
    if (!blob) { setFile(undefined); return; }
    const url = URL.createObjectURL(blob);
    setFile({ blob, url });
    return () => URL.revokeObjectURL(url);
  }, [blob]);
  return file?.blob === blob ? file?.url : undefined;
}

function colorFor(accent: string) {
  const rgb = [1, 3, 5].map(i => parseInt(accent.slice(i, i + 2), 16) / 255);
  const [r, g, b] = rgb.map(v => v <= .04045 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4);
  return .2126*r + .7152*g + .0722*b > .179 ? "#000" : "#fff";
}

const pad = (n: number) => String(n).padStart(2, "0");

export default function App({config, media, customize, tools, versionId, preview, suspended}: Props) {
  const { title, series, theme, episodes } = config;
  const Icon = { film: Film, clapper: Clapperboard, play: Play, tv: Tv }[theme.icon];
  const key = "glowbom.drama.position." + versionId;
  const [position, setPosition] = useState<Position>(() => preview ? { episode: 0, scene: 0, elapsed: 0 } : resume(key, config));
  const [watch, setWatch] = useState(false);
  const [playing, setPlaying] = useState(false);
  const [ended, setEnded] = useState(false);
  const [error, setError] = useState("");
  const [warning, setWarning] = useState("");
  const video = useRef<HTMLVideoElement>(null);
  const { episode, scene, elapsed } = position;
  const part = episodes[episode];
  const now = part.scenes[scene];
  const first = episode === 0 && scene === 0;
  const lastScene = scene === part.scenes.length - 1;
  const finale = episode === episodes.length - 1 && lastScene;
  const source = now.media ? media.get(now.media) : undefined;
  const clip = source?.type.startsWith("video/");
  const url = useURL(source);
  const cover = useURL([...media.values()].find(file => file.type.startsWith("image/")));
  const coverArt = cover || (media.size ? undefined : poster);
  const still = series === "The Last Call" && !media.size ? { coast: poster, table, chair, pier }[storyStill(episode, scene)] : undefined;
  const canResume = !first || elapsed > 0;
  const active = watch && playing && !suspended && !ended;

  function go(episode: number, scene = 0) {
    setError(""); setEnded(false);
    setPosition({ episode, scene, elapsed: 0 });
    setWatch(true); setPlaying(true);
  }
  function next() {
    if (finale) { setEnded(true); setPlaying(false); }
    else if (lastScene) go(episode + 1);
    else go(episode, scene + 1);
  }
  function back() {
    if (first) go(0);
    else if (scene > 0) go(episode, scene - 1);
    else go(episode - 1, episodes[episode - 1].scenes.length - 1);
  }
  function toggle() {
    if (ended) { go(0); return; }
    if (clip && video.current) {
      const element = video.current;
      if (!element.paused) element.pause();
      else element.play().catch(() => { if (video.current === element) setPlaying(false); });
    } else setPlaying(!playing);
  }

  useEffect(() => {
    if (preview || !watch) return;
    try { localStorage.setItem(key, JSON.stringify(ended ? { episode: 0, scene: 0, elapsed: 0 } : position)); }
    catch { setWarning("Playback works, but this browser could not save your place."); }
  }, [key, position, ended, preview, watch]);

  useEffect(() => {
    function hide() {
      if (document.hidden) setPlaying(false);
    }
    document.addEventListener("visibilitychange", hide);
    return () => document.removeEventListener("visibilitychange", hide);
  }, []);

  useEffect(() => {
    if (suspended) setPlaying(false);
  }, [suspended]);

  useEffect(() => {
    const element = video.current;
    if (!active) { element?.pause(); return; }
    if (clip) {
      if (element && element.paused) {
        let stale = false;
        element.play().catch(() => { if (!stale) setPlaying(false); });
        return () => { stale = true; };
      }
      return;
    }
    if (source && !url) return;
    if (elapsed >= now.seconds) { next(); return; }
    const timeout = window.setTimeout(() => setPosition(old => ({ ...old, elapsed: old.elapsed + 1 })), 1000);
    return () => window.clearTimeout(timeout);
  }, [active, clip, url, source, now, elapsed, scene, episode]);

  const showError = () => {
    setPlaying(false);
    setError("This browser cannot play this scene. Try a different format in Customize or skip ahead.");
  };
  return <main className="drama" data-palette={theme.palette} data-font={theme.font} data-appearance={theme.appearance}
    style={{ "--accent": theme.accent, "--on-accent": colorFor(theme.accent) } as CSSProperties}>
    <header className="dr-top">
      <h1>{config.logo ? <img src={config.logo} alt="" className="remix-logo"/> : <span><Icon/></span>}{title}</h1>
      {tools}{customize}
    </header>
    {!preview && <p className="dr-privacy">Drop a series ZIP here. Files stay in this browser.</p>}
    {watch ? <section className="dr-stage" aria-label="Scene player">
      <div className="dr-playing">
        <span>Episode {episode + 1} · {part.title}</span>
        <button aria-label="Back to series" onClick={() => { setPlaying(false); setWatch(false); }}><X/></button>
      </div>
      {ended ? <div className="dr-end">
        <p>End of series</p>
        <h2>{series}</h2>
        <button onClick={() => go(0)}><RotateCcw/> Play again</button>
      </div> : <>
        <div className="dr-frame" data-original={(!source && !!coverArt) || (series === "The Last Call" && !clip && !!now.media?.match(/^media\/(coast|table|chair|pier)\.webp$/))}>
          {clip ? url && <video key={episode + "." + scene} src={url} ref={video} playsInline controls
              aria-label={part.title} onEnded={next} onError={showError}
              onLoadedMetadata={e => { if (elapsed && elapsed < e.currentTarget.duration) e.currentTarget.currentTime = elapsed; }}
              onPlay={() => setPlaying(true)}
              onPause={e => { if (!e.currentTarget.ended) setPlaying(false); }}
              onTimeUpdate={e => {
                if (e.currentTarget !== video.current || e.currentTarget.ended) return;
                const elapsed = Math.floor(e.currentTarget.currentTime);
                if (Number.isFinite(elapsed)) setPosition(old => old.elapsed === elapsed ? old : {...old, elapsed});
              }}/> :
            (url || still || coverArt) && <img src={url || still || coverArt} alt="" onError={showError}/>}
          <div className="dr-line" aria-live="polite">
            {now.speaker && <strong>{now.speaker}</strong>}<p>{now.text}</p>
          </div>
        </div>
        {error && <p role="alert">{error}</p>}
        <div className="dr-transport">
          <button onClick={back} aria-label={first ? "Restart scene" : "Previous scene"}>{first ? <RotateCcw/> : <ChevronLeft/>}</button>
          <button className="dr-primary" onClick={toggle} aria-label={playing ? "Pause" : "Play"}>
            {playing ? <Pause/> : <Play/>}
          </button>
          <button onClick={next} aria-label={finale ? "Finish series" : lastScene ? "Next episode" : "Next scene"}><ChevronRight/></button>
          <label>Scene {scene + 1} of {part.scenes.length}
            <input type="range" min={1} max={part.scenes.length} aria-label="Choose scene" value={scene + 1}
              onChange={e => go(episode, +e.target.value - 1)} disabled={part.scenes.length === 1}/>
          </label>
        </div>
      </>}
    </section> : <section className="dr-hero" aria-label="Series">
      {coverArt && <img src={coverArt} alt=""/>}
      <div className="dr-intro">
        <strong>{config.genre} <span>·</span> {episodes.length} {episodes.length === 1 ? "episode" : "episodes"}</strong>
        <h2>{series}</h2>
        <p>{config.synopsis}</p>
        <button onClick={() => { if (ended) go(0); else { setWatch(true); setPlaying(true); } }}>
          <Play fill="currentColor"/>{canResume && !ended ? "Resume episode " + (episode + 1) : "Play episode 1"}
        </button>
      </div>
    </section>}
    <section className="dr-episodes" aria-label="Episodes">
      <h2>Episodes</h2>
      <div>
        {episodes.map((item, index) => <button key={index} onClick={() => go(index)}
            aria-current={index === episode && !ended ? "true" : undefined}>
          <span>{pad(index + 1)}</span>
          <span>{item.title}
            <small>{item.scenes.length} {item.scenes.length === 1 ? "scene" : "scenes"}</small>
          </span>
          <Play size={16} fill="currentColor"/>
        </button>)}
      </div>
    </section>
    {warning && <p role="status">{warning}</p>}
  </main>;
}
