import { useState } from "react";
import { Link, NavLink, Outlet } from "react-router-dom";
import { Menu, X, ArrowUpRight } from "lucide-react";
const nav=[["About","/about"],["Projects","/projects"],["Activities","/activities"],["Trips","/trips"],["Blog","/blog"],["Media","/media"],["Links","/links"]];
export default function Layout(){
 const [open,setOpen]=useState(false);
 return <div className="site-shell">
  <header className="topbar"><div className="container nav-wrap"><Link to="/" className="brand" onClick={()=>setOpen(false)}>edmundo<span>.com</span></Link>
   <button className="mobile-toggle" aria-label="Toggle navigation" onClick={()=>setOpen(!open)}>{open?<X/>:<Menu/>}</button>
   <nav className={open?"nav-links open":"nav-links"}>{nav.map(([label,to])=><NavLink key={to} to={to} onClick={()=>setOpen(false)}>{label}</NavLink>)}<Link to="/contact" className="nav-contact" onClick={()=>setOpen(false)}>Say hello <ArrowUpRight size={15}/></Link></nav>
  </div></header>
  <main><Outlet/></main>
  <footer className="footer"><div className="container footer-inner"><Link to="/" className="brand">edmundo<span>.com</span></Link><p>A personal home base for things worth keeping.</p><span>Business work at <a href="https://unwhelm.net">unwhelm.net <ArrowUpRight size={13}/></a></span><small>© 2026 Edmund Landgraf</small></div></footer>
 </div>
}
