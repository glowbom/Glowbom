import type { Topic } from './config'

function Ocean() {
  return <>
    <path d="M0 99Q45 87 92 107T190 105T320 91V128H0Z" fill="#168396"/>
    <path d="M0 122Q62 95 128 117T254 112T320 110V128H0Z" fill="#08627b"/>
    <g stroke="#c3f6ff" strokeWidth="2" fill="none">
      <circle cx="248" cy="62" r="5"/><circle cx="256" cy="43" r="8"/><circle cx="243" cy="26" r="3"/>
      <circle cx="85" cy="87" r="4"/><circle cx="77" cy="74" r="2"/>
    </g>
    <g stroke="#242050" strokeWidth="2.6" strokeLinejoin="round" strokeLinecap="round" fill="#ff843a">
      <path d="M129 46Q139 5 171 17Q183 20 192 41M138 88Q148 124 174 108L186 86"/>
      <path d="M128 66Q76 14 93 66Q76 118 128 66"/>
      <path d="M112 66Q142 19 189 32Q217 40 227 66Q218 94 182 99Q141 106 112 66Z"/>
      <path fill="#fff8df" d="M127 47Q132 42 142 37Q130 65 145 92L130 84Q122 66 127 47ZM172 30Q184 30 192 33Q167 64 193 97Q185 100 171 100Q145 68 172 30Z"/>
      <path d="M169 66Q134 54 149 77Q158 87 169 66Z"/>
      <circle cx="201" cy="56" r="5.5" fill="#242050"/>
      <circle cx="202" cy="54" r="1.7" fill="white" stroke="none"/>
      <path d="M207 71Q213 79 222 74" fill="none"/>
    </g>
  </>
}

function World() {
  return <>
    <ellipse cx="155" cy="114" rx="69" ry="6" fill="#4632b2"/>
    <g stroke="#242050" strokeWidth="2.4" strokeLinejoin="round">
      <circle cx="156" cy="63" r="50" fill="#65dcff"/>
      <path fill="#b1f569" d="M106 64q0-33 32-48l13 9-4 12-18 3-6 10-10 2 4 14 15 1 4 6 15 4 4 14-13 2-4 15q-31-13-32-44zM162 14q33 4 43 40l-15-3-3-9-11-3-13 3-6-9 11-10zM164 65l9-11 13 1 6 8 11 7-12 10-4 15-11 3-1-16-14-6z"/>
      <path d="M128 30q5-5 10-7" fill="none" stroke="white" strokeWidth="4" strokeLinecap="round"/>
    </g>
    <path d="M99 62C27 115 126 122 233 44" fill="none" stroke="#fff9d9" strokeWidth="2.5" strokeDasharray="6 5"/>
    <g stroke="#242050" strokeLinejoin="round" strokeWidth="2.3">
      <path d="M215 28l50-13-26 42-5-15-15 1 8-9z" fill="#fff6df"/>
      <path d="M227 34l38-19-31 27-15 1z" fill="#ffb954"/>
    </g>
  </>
}

function Satellite({ moon }: { moon: boolean }) {
  return <g transform="rotate(-20 160 64)" stroke="#16164a" strokeWidth="2.4">
    <circle cx="160" cy="64" r="49" fill={moon ? '#d7eff9' : '#ffb55b'}/>
    {moon ? <g fill="#89aed1" stroke="none">
      <circle cx="136" cy="45" r="13"/><circle cx="144" cy="91" r="8"/>
      <circle cx="178" cy="76" r="19"/><circle cx="174" cy="29" r="6"/>
    </g> : <>
      <path d="M120 36q44 15 80 0M118 90q43 14 84 0" fill="none" stroke="#f47e50" strokeWidth="7"/>
      <path d="M112 56C25 70 290 70 208 56v-6C362 85-40 85 112 50z" fill="#ebfaf9"/>
    </>}
  </g>
}

export default function Poster({ art }: { art: Topic['art'] }) {
  return <span className="quiz-poster" data-art={art} aria-hidden="true">
    <svg viewBox="0 0 320 128">
      {art === 'ocean' ? <Ocean/> : art === 'world' ? <World/> :
        art === 'stars' ? <path fill="#ffcf67" stroke="#251856" strokeWidth="3" strokeLinejoin="round"
          d="m160 9 16 33 38 6-27 27 7 38-34-18-34 18 7-38-27-27 38-6z"/> :
          <Satellite moon={art === 'moon'}/>}
      <path fill="#fff5ce" d="m67 21 3 10 10 3-10 3-3 10-3-10-10-3 10-3zM277 48l2 7 7 2-7 2-2 7-2-7-7-2 7-2z"/>
      <circle cx="26" cy="65" r="3" fill="#fdc056"/>
      <circle cx="85" cy="14" r="2.5" fill="white"/>
      <circle cx="293" cy="27" r="3" fill="#f4ff8f"/>
    </svg>
  </span>
}
