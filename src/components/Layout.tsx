import { useState } from "react";
import { Link, NavLink, Outlet } from "react-router-dom";
import { Menu, X, ArrowUpRight } from "lucide-react";
const nav=[["Home","/"],["About","/About"],["Projects","/Portfolio"],["Activities","/Activities"],["Trips","/Trips"],["Blog","/Blog"],["Media","/PhotosVideos"],["Links","/Links"],["Contact","/Contact"]];
export default function Layout(){
 const [open,setOpen]=useState(false);
 return <div className="site-shell"><header className="topbar"><div className="container nav-wrap"><Link to="/" className="brand" onClick={()=>setOpen(false)}>edmundo.com</Link><button className="mobile-toggle" aria-label="Toggle navigation" onClick={()=>setOpen(!open)}>{open?<X/>:<Menu/>}</button><nav className={open?"nav-links open":"nav-links"}>{nav.map(([label,to])=><NavLink key={to} to={to} end={to==="/"} onClick={()=>setOpen(false)}>{label}</NavLink>)}</nav></div></header><main><Outlet/></main><footer className="footer"><div className="container footer-inner"><span>© 2026 edmundo.com</span><span>Business work at <a href="https://unwhelm.net">unwhelm.net <ArrowUpRight size={13}/></a></span></div></footer></div>
}
