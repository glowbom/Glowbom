import { ChevronDown, ChevronUp, Paperclip, Plus, X } from "lucide-react";
import { useState } from "react";
import type { Config, Scene } from "./config";
import type { Media } from "./archive";

type Props = {
  draft: Config;
  change: (config: Config) => void;
  media: Media;
  attach: (file: File, update: (path: string) => void) => void;
};

const newScene = (): Scene => ({ speaker: "", text: "A new scene begins.", seconds: 6 });

function move<T>(items: T[], i: number, j: number) {
  const next = [...items];
  [next[i], next[j]] = [next[j], next[i]];
  return next;
}

export default function Setup({ draft, change, media, attach }: Props) {
  const [part, setPart] = useState(0);
  const [line, setLine] = useState(0);
  const episodes = draft.episodes;
  const episode = episodes[part];
  const scenes = episode.scenes;
  const scene = scenes[line];
  function select(i: number) {
    setPart(i);
    setLine(0);
  }
  function editEpisodes(next: Config["episodes"]) { change({ ...draft, episodes: next }); }
  function editEpisode(patch: Partial<typeof episode>) {
    editEpisodes(episodes.map((item, i) => i === part ? { ...episode, ...patch } : item));
  }
  function editScene(patch: Partial<Scene>) {
    editEpisode({ scenes: scenes.map((item, i) => i === line ? { ...scene, ...patch } : item) });
  }
  function removeEpisode() {
    if (!window.confirm("Remove this episode and its scenes from the draft? Your saved series stays unchanged.")) return;
    editEpisodes(episodes.filter((_, i) => i !== part));
    select(Math.max(0, part - 1));
  }
  function removeScene() {
    if (!window.confirm("Remove this scene from the draft? Your saved series stays unchanged.")) return;
    editEpisode({ scenes: scenes.filter((_, i) => i !== line) });
    setLine(Math.max(0, line - 1));
  }
  return <>
    <div className="r-theme">
      <label>Series title<input value={draft.series} maxLength={72} onChange={e => change({...draft, series:e.target.value})}/></label>
      <label>Genre<input value={draft.genre} maxLength={40} onChange={e => change({...draft, genre:e.target.value})}/></label>
    </div>
    <label>Synopsis<textarea rows={3} value={draft.synopsis} maxLength={360} onChange={e => change({...draft, synopsis:e.target.value.replace(/[\n\r\t]/g, " ")})}/></label>
    <details className="dr-editor">
      <summary>Episodes and scenes</summary>
      <label>Episode
        <select value={part} onChange={e => select(+e.target.value)}>
          {episodes.map((item,i) => <option key={i} value={i}>{i+1}. {item.title}</option>)}
        </select>
      </label>
      <div className="r-tools">
        {part > 0 && <button aria-label="Move episode up" onClick={() => { editEpisodes(move(episodes, part, part-1)); setPart(part-1); }}><ChevronUp/></button>}
        {part < episodes.length-1 && <button aria-label="Move episode down" onClick={() => { editEpisodes(move(episodes, part, part+1)); setPart(part+1); }}><ChevronDown/></button>}
        {episodes.length < 24 && <button onClick={() => {
          editEpisodes([...episodes, { title: "New episode", scenes: [newScene()] }]);
          select(episodes.length);
        }}><Plus/>Add episode</button>}
        {episodes.length > 1 && <button aria-label="Remove episode" onClick={removeEpisode}><X/>Episode</button>}
      </div>
      <label>Episode title<input maxLength={72} value={episode.title} onChange={e => editEpisode({title:e.target.value})}/></label>
      <label>Scene
        <select value={line} onChange={e => setLine(+e.target.value)}>
          {scenes.map((item, i) => <option key={i} value={i}>{i+1}. {item.text.slice(0,42)}</option>)}
        </select>
      </label>
      <div className="r-tools">
        {line > 0 && <button aria-label="Move scene up" onClick={() => { editEpisode({scenes:move(scenes,line,line-1)}); setLine(line-1); }}><ChevronUp/></button>}
        {line < scenes.length-1 && <button aria-label="Move scene down" onClick={() => { editEpisode({scenes:move(scenes,line,line+1)}); setLine(line+1); }}><ChevronDown/></button>}
        {scenes.length < 40 && <button onClick={() => { editEpisode({scenes:[...scenes,newScene()]}); setLine(scenes.length); }}><Plus/>Add scene</button>}
        {scenes.length > 1 && <button aria-label="Remove scene" onClick={removeScene}><X/>Scene</button>}
      </div>
      <div className="r-theme">
        <label>Speaker (optional)<input maxLength={40} value={scene.speaker} onChange={e => editScene({speaker:e.target.value})}/></label>
        <label>Seconds<input type="number" min={1} max={120} value={scene.seconds || ""}
          onChange={e => editScene({seconds:Number(e.target.value)})}/></label>
      </div>
      <label>Caption or dialogue<textarea maxLength={500} rows={3} value={scene.text} onChange={e => editScene({text:e.target.value})}/></label>
      {media.size > 0 && <label>Scene media
        <select value={scene.media ?? ""} onChange={e => editScene({ media: e.target.value || undefined })}>
          <option value="">Use background</option>
          {[...media.keys()].map((path,i) => <option key={path} value={path}>File {i+1} · {path}</option>)}
        </select>
      </label>}
      <label><Paperclip size={15}/> Attach image or video
        <input type="file" accept=".png,.jpg,.jpeg,.webp,.mp4,.webm" onChange={e => {
          const file = e.target.files?.[0];
          e.target.value = "";
          if (file) attach(file, path => editScene({media:path}));
        }}/>
      </label>
      <p>Videos play to the end. Seconds apply to still scenes. Only attached files are included in the ZIP.</p>
    </details>
  </>;
}
