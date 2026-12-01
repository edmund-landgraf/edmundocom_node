import { createHmac, randomBytes, scryptSync, timingSafeEqual } from "node:crypto";
import type { Request, Response, NextFunction } from "express";
const cookieName="edmu_admin";
const secret=()=>process.env.SESSION_SECRET||"";
export function issueAdminCookie(user:string){const payload=Buffer.from(JSON.stringify({user,exp:Date.now()+7200000,nonce:randomBytes(16).toString("hex")})).toString("base64url");const sig=createHmac("sha256",secret()).update(payload).digest("base64url");return payload+"."+sig}
export function readAdminCookie(req:Request){const raw=req.headers.cookie?.split(";").map(s=>s.trim()).find(s=>s.startsWith(cookieName+"="))?.slice(cookieName.length+1);if(!raw||!secret())return null;const [payload,sig]=raw.split(".");if(!payload||!sig)return null;const expected=createHmac("sha256",secret()).update(payload).digest();let actual:Buffer;try{actual=Buffer.from(sig,"base64url")}catch{return null}if(actual.length!==expected.length||!timingSafeEqual(actual,expected))return null;try{const d=JSON.parse(Buffer.from(payload,"base64url").toString()) as {user:string;exp:number};return d.exp>Date.now()?d:null}catch{return null}}
export function adminOnly(req:Request,res:Response,next:NextFunction){if(!readAdminCookie(req))return res.status(401).json({error:"Admin sign-in required"});next()}
export function passwordMatches(password:string,encoded:string){const [salt,hash]=encoded.split(":");if(!salt||!hash||!/^[a-f0-9]+$/i.test(hash))return false;const expected=Buffer.from(hash,"hex"),actual=scryptSync(password,salt,expected.length);return expected.length===actual.length&&timingSafeEqual(expected,actual)}
export function setAdminCookie(res:Response,user:string){res.cookie(cookieName,issueAdminCookie(user),{httpOnly:true,secure:process.env.NODE_ENV==="production",sameSite:"lax",path:"/",maxAge:7200000})}
export function clearAdminCookie(res:Response){res.clearCookie(cookieName,{httpOnly:true,secure:process.env.NODE_ENV==="production",sameSite:"lax",path:"/"})}
export function adminSessionId(req:Request){return readAdminCookie(req)?.user||null}
