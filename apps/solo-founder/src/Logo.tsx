function Lettering({ text, y, width }: { text: string, y: number, width: number }) {
  const top = text === 'SOLO'
  const label = (dy: number, color: string, stroke: string, weight: number) =>
    <text x={top ? 53 : 29} y={y + dy} textLength={width} lengthAdjust="spacingAndGlyphs"
      fontSize={top ? 157 : 126} fill={color} stroke={stroke} strokeWidth={weight} strokeLinejoin="round" paintOrder="stroke">
      {text}
    </text>
  return <>
    {label(13, '#130f26', '#130f26', 20)}
    {label(1, '#18142f', '#18142f', 19)}
    {label(9, top ? '#8e83a0' : '#b94523', top ? '#8e83a0' : '#b94523', 4)}
    {label(5, top ? '#cbbdbe' : '#ef7b22', top ? '#cbbdbe' : '#ef7b22', 4)}
    {label(0, top ? 'url(#pearl)' : 'url(#gold)', top ? '#fffdf5' : '#fff6a0', 4)}
  </>
}

function Spark({x,y,r}: {x:number, y:number, r:number}) {
  return <path transform={`translate(${x} ${y}) scale(${r / 12})`} fill="#fff399"
    d="M0-15 Q2 -3 12 0 Q2 2 0 15 Q-2 2 -12 0 Q-2 -2 0 -15Z"/>
}

export function Logo() {
  return <h1 className="logo" aria-label="Solo Founder">
    <svg viewBox="0 0 565 309" aria-hidden="true" fill="none">
      <defs>
        <linearGradient id="pearl" x2="0" y2="1">
          <stop stopColor="#ffffff"/><stop offset="1" stopColor="#ffeecc"/>
        </linearGradient>
        <linearGradient id="gold" x2="0" y2="1">
          <stop stopColor="#ffed77"/><stop offset=".43" stopColor="#ffd144"/><stop offset="1" stopColor="#ff9e22"/>
        </linearGradient>
        <linearGradient id="shell" x2="1" y2=".15">
          <stop stopColor="#ffd6b4"/><stop offset=".34" stopColor="#fff"/><stop offset="1" stopColor="#adaace"/>
        </linearGradient>
        <linearGradient id="fin" x2="1" y2="1">
          <stop stopColor="#ff8862"/><stop offset=".6" stopColor="#f84b36"/><stop offset="1" stopColor="#ab222d"/>
        </linearGradient>
      </defs>
      <g transform="rotate(-4 271 154) skewX(-5)" fontFamily="'Lilita One',sans-serif" fontWeight="400">
        <Lettering text="SOLO" y={155} width={353}/>
        <Lettering text="FOUNDER" y={263} width={521}/>
      </g>
      <g className="rocket" transform="translate(471 75) rotate(40)" stroke="#211831" strokeWidth="5" strokeLinejoin="round">
        <path d="M-17 37 Q-32 60 0 101 Q29 65 16 37Z" fill="#ff7935"/>
        <path d="M-9 41 Q-13 60 0 81 Q14 57 9 41" fill="#ffef75" stroke="none"/>
        <path d="M-24 -4 Q-52 10 -47 55 L-19 35 M24 -4 Q52 10 47 55 L19 35" fill="url(#fin)"/>
        <path d="M-19 29 L-19 45 Q0 51 19 45 L19 29" fill="#73719a"/>
        <path d="M0 -77 C-35 -49 -39 1 -21 35 Q0 41 21 35 C39 1 35 -49 0 -77Z" fill="url(#shell)"/>
        <path d="M0 -77 Q-17 -62 -23 -39 Q0 -34 23 -39 Q17 -62 0 -77" fill="url(#fin)"/>
        <circle cy="-9" r="18" fill="#565780"/>
        <circle cy="-9" r="13" fill="#62e2fa" stroke="none"/>
        <ellipse cx="-4" cy="-14" rx="5" ry="3.5" stroke="none" fill="white"/>
        <path d="M0 17 Q-9 28 0 52 Q9 28 0 17" fill="url(#fin)" strokeWidth="3"/>
      </g>
      <Spark x={27} y={101} r={15}/><Spark x={48} y={68} r={6}/>
      <Spark x={405} y={30} r={9}/><Spark x={535} y={109} r={15}/><Spark x={558} y={79} r={6}/>
    </svg>
  </h1>
}
