import type { CSSProperties, ReactNode } from "react";
import { ArrowDownLeft, ArrowUpRight, BriefcaseBusiness, ChevronLeft, ChevronRight, Croissant, House, Pencil, Plus, ReceiptText, Wallet } from "lucide-react";
import type { Config } from "./config";
import Editor from "./Editor";
import { buttonColor, decimal, edit, localDay, moveMonth, summary } from "./ledger";
import { useLedger } from "./storage";
import "./styles.css";

type Props = { config:Config; versionId:string; preview:boolean; customize:ReactNode };
type Month = ReturnType<typeof summary>;
type Money = (amount:number) => string;

function Spending({stats,money}:{stats:Month;money:Money}) {
  let angle = 0;
  const slices = stats.spending.map(c => {
    const start = angle;
    angle += 360*c.total/stats.expenses;
    return c.color+" "+start+"deg "+angle+"deg";
  });
  return <section className="spending panel">
    <h2>Spending by category</h2>
    <div className="breakdown">
      <div className="chart" aria-hidden="true" style={slices.length ? {background:"conic-gradient("+slices.join(",")+")"} : {}}>
        <span><Wallet size={26}/></span>
      </div>
      {!slices.length ? <p>Your spending will appear here when you add an expense.</p> :
        <ul>{stats.spending.map(c => <li key={c.name}>
          <i style={{background:c.color}}/><span>{c.name}</span><b>{money(c.total)}</b>
        </li>)}</ul>}
    </div>
  </section>;
}

function Overview({stats,money,open}:{stats:Month;money:Money;open:() => void}) {
  const left = stats.budget - stats.expenses;
  const net = money(stats.net);
  const income = money(stats.income);
  const expenses = money(stats.expenses);
  return <section className="overview">
    <div className="balance">
      <svg className="hills" aria-hidden="true" viewBox="0 0 540 188" preserveAspectRatio="none">
        <circle cx="449" cy="66" r="35" fill="#fff4bf"/>
        <path d="M0 100Q97 134 202 95T387 87Q432 98 540 40V188H0Z" fill="#ffffff51"/>
        <path d="M0 150C166 107 226 202 388 96Q463 43 540 62V188H0Z" fill="#ffffff4a"/>
        <path d="M0 130Q108 100 262 133T540 68V188H0Z" fill="#091f2c4d"/>
        <path d="M0 159C244 163 342 87 540 134V188H0Z" fill="#04151a67"/>
      </svg>
      <div>Net this month</div>
      <strong data-net="" data-long={net.length > 10}>{net}</strong>
      <div className="totals">
        <div><span><ArrowDownLeft/>Income</span><b data-income="" data-long={income.length > 10}>{income}</b></div>
        <div><span><ArrowUpRight/>Expenses</span><b data-expenses="" data-long={expenses.length > 10}>{expenses}</b></div>
      </div>
    </div>
    <div className="budget">
      <div className="row">
        <h2>Monthly budget</h2>
        <button onClick={open}><Pencil size={16}/>{stats.budget ? "Edit budget" : "Set budget"}</button>
      </div>
      {stats.budget ? <>
        <progress aria-label="Budget used" value={Math.min(stats.expenses,stats.budget)} max={stats.budget}/>
        <div className="row"><b data-budget="" className={left < 0 ? "over" : ""}>
          {money(Math.abs(left))} {left < 0 ? "over budget" : "left"}
        </b><span>{money(stats.budget)} limit</span></div>
      </> : <p>Set a spending limit to see how much you have left.</p>}
    </div>
  </section>;
}

export default function App({config,versionId,preview,customize}:Props) {
  const {ledger,update,warning,invalid,backup} = useLedger(config,versionId,preview);
  const {theme} = config;
  const stats = summary(ledger,config);
  const format = new Intl.NumberFormat("en-US",{style:"currency",currency:config.currency});
  const money:Money = cents => format.format(cents/100);
  const monthName = new Date(ledger.month+"-01T12:00:00").toLocaleDateString("en-US",{month:"long",year:"numeric"});
  const now = localDay().slice(0,7);
  const go = (month:string) => update({...ledger,month});
  const Icon = {wallet:Wallet,work:BriefcaseBusiness,bakery:Croissant,home:House}[theme.icon];
  const style = {"--action":buttonColor(theme.accent),colorScheme:theme.appearance === "system" ? "light dark" : theme.appearance} as CSSProperties;
  return <div className="money" data-density={theme.density} data-layout={theme.layout} data-font={theme.font}
    data-palette={theme.palette} style={style} data-unsaved={warning && !invalid ? "true" : undefined}>
    <div className="wrap">
      <header className="row">
        <h1>{config.logo ? <img className="remix-logo" src={config.logo} alt=""/> : <span><Icon/></span>}{config.title}</h1>
        {customize}
      </header>
      {warning && <div className="notice">
        <div role="alert">{warning}</div>
        {!invalid && <button onClick={() => update(ledger)}>Retry save</button>}
        <button onClick={backup}>Download private backup</button>
      </div>}
      {!invalid && <>
        <div className="row tools">
          <div className="month">
            <button aria-label="Previous month" disabled={ledger.month === "1000-01"} onClick={() => go(moveMonth(ledger.month,-1))}><ChevronLeft/></button>
            <h2 aria-live="polite">{monthName}</h2>
            <button aria-label="Next month" disabled={ledger.month === "9999-12"} onClick={() => go(moveMonth(ledger.month,1))}><ChevronRight/></button>
          </div>
          {now !== ledger.month && <button onClick={() => go(now)}>This month</button>}
          <button className="primary" onClick={() => update({...ledger,draft:edit(ledger.month)})}><Plus size={20}/>Add entry</button>
        </div>
        <main>
          <div className="summary">
            <Overview stats={stats} money={money} open={() => update({...ledger,budgetDraft:stats.budget ? decimal(stats.budget) : ""})}/>
            <Spending stats={stats} money={money}/>
          </div>
          <section className="entries panel">
            <div className="row"><h2>Transactions</h2><span>{preview ? "Sample data" : "This browser"} · {config.currency}</span></div>
            {stats.entries.length ? <ul>{stats.entries.map(e => {
              const income = e.kind === "income";
              const Direction = income ? ArrowDownLeft : ArrowUpRight;
              const category = config.categories[e.category];
              const when = new Date(e.date+"T12:00:00").toLocaleDateString("en-US",{month:"short",day:"numeric"});
              return <li key={e.id}>
                <button className="entry" aria-label={"Edit "+e.label} aria-describedby={"detail-"+e.id}
                  onClick={() => update({...ledger,draft:edit(ledger.month,e)})}>
                  <span className="direction" style={{"--tag":category.color} as CSSProperties}><Direction size={21}/></span>
                  <span className="details" id={"detail-"+e.id}>
                    <span><b>{e.label}</b><small>{category.name} · {when}</small></span>
                    <strong className={e.kind}>{income ? "+" : "−"}{money(e.cents)}</strong>
                  </span>
                  <ChevronRight className="chevron" size={18}/>
                </button>
              </li>;
            })}</ul> : <div className="empty">
              <span><ReceiptText size={40}/></span>
              <h3>No entries this month</h3>
              <p>Choose Add entry to record an expense or income. Customize lets you try Bakery Budget with sample entries.</p>
            </div>}
          </section>
        </main>
        {(ledger.draft || ledger.budgetDraft !== null) &&
          <Editor ledger={ledger} config={config} update={update} monthName={monthName} notice={warning}/>}
      </>}
    </div>
  </div>;
}
