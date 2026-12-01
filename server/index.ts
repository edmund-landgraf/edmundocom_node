import express from "express";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { randomInt, timingSafeEqual, scryptSync } from "node:crypto";
import { z } from "zod";
import { marked } from "marked";
import { prisma } from "./db";

const app=express();
app.use(express.json({limit:"32kb"}));
app.use(express.urlencoded({extended:false,limit:"32kb"}));
app.use((req,res,next)=>{const admin=req.headers.cookie?.split(";").map(x=>x.trim()).find(x=>x.startsWith("edmu_admin="))?.slice(11);res.locals.isAdmin=!!admin&&admin===process.env.ADMIN_SESSION_TOKEN;next()});
const admin=(req:express.Request,res:express.Response,next:express.NextFunction)=>{const token=req.headers.cookie?.split(";").map(x=>x.trim()).find(x=>x.startsWith("edmu_admin="))?.slice(11);if(!process.env.ADMIN_SESSION_TOKEN||token!==process.env.ADMIN_SESSION_TOKEN)return res.status(401).json({error:"Admin sign-in required"});next()};
app.get("/api/health",async(_req,res)=>{try{await prisma.$queryRaw`SELECT 1`;res.json({ok:true,database:"connected"})}catch{res.status(503).json({ok:false,database:"unavailable"})}});
app.get("/api/posts",async(_req,res)=>res.json(await prisma.blogPost.findMany({where:{published:true},orderBy:{publishedAt:"desc"},select:{slug:true,title:true,summary:true,tags:true,publishedAt:true}})));
app.get("/api/posts/:slug",async(req,res)=>{const p=await prisma.blogPost.findFirst({where:{slug:req.params.slug,published:true}});if(!p)return res.status(404).json({error:"Post not found"});res.json({...p,html:marked.parse(p.body)})});
app.get("/api/media",async(_req,res)=>res.json(await prisma.mediaItem.findMany({where:{published:true},orderBy:{createdAt:"desc"}})));
app.get("/api/links",async(_req,res)=>res.json(await prisma.publicLink.findMany({where:{published:true},orderBy:{sortOrder:"asc"}})));
const contactSchema=z.object({name:z.string().trim().min(2).max(100),email:z.string().trim().email().max(160),subject:z.string().trim().min(2).max(140),message:z.string().trim().min(10).max(4000),website:z.string().max(0).optional(),captcha:z.string().regex(/^\d{1,2}$/)});
app.post("/api/contact",async(req,res)=>{const parsed=contactSchema.safeParse(req.body);if(!parsed.success)return res.status(400).json({error:"Please check the form and try again."});const captcha=Number(parsed.data.captcha),left=Number(req.body.captchaLeft),right=Number(req.body.captchaRight);if(!Number.isInteger(left)||!Number.isInteger(right)||left+right!==captcha)return res.status(400).json({error:"Please answer the captcha correctly."});const {name,email,subject,message}=parsed.data;await prisma.contactMessage.create({data:{name,email,subject,message}});try{if(process.env.SMTP_HOST){const nodemailer=(await import("nodemailer")).default;const transport=nodemailer.createTransport({host:process.env.SMTP_HOST,port:Number(process.env.SMTP_PORT||587),secure:Number(process.env.SMTP_PORT)===465,auth:process.env.SMTP_USER?{user:process.env.SMTP_USER,pass:process.env.SMTP_PASSWORD}:undefined});await transport.sendMail({from:process.env.SMTP_FROM,to:process.env.CONTACT_TO,replyTo:email,subject:`edmundo.com contact: ${subject.replace(/[\\r\\n]/g," ")}`,text:`Name: ${name}\nEmail: ${email}\nSubject: ${subject}\n\nMessage:\n${message}`})}else return res.status(503).json({error:"Contact email is not configured yet."})}catch{return res.status(502).json({error:"Email delivery failed. Please try again later."})}res.status(201).json({ok:true,message:"Thanks. Your message has been received."})});

app.post("/api/admin/login",(req,res)=>{const input=z.object({userName:z.string().min(1),password:z.string().min(1)}).safeParse(req.body);if(!input.success)return res.status(400).send("Invalid login");const userOk=input.data.userName===process.env.ADMIN_USERNAME;const passwordOk=input.data.password===process.env.ADMIN_PASSWORD;if(!userOk||!passwordOk||!process.env.ADMIN_SESSION_TOKEN)return res.status(401).send("Invalid admin login");res.setHeader("Set-Cookie",`edmu_admin=${process.env.ADMIN_SESSION_TOKEN}; HttpOnly; Secure; SameSite=Lax; Path=/; Max-Age=7200`);res.redirect("/Admin")});
app.post("/api/admin/logout",(req,res)=>{res.setHeader("Set-Cookie","edmu_admin=; HttpOnly; Secure; SameSite=Lax; Path=/; Max-Age=0");res.redirect("/")});
app.get("/api/admin/posts",admin,async(_req,res)=>res.json(await prisma.blogPost.findMany({orderBy:{updatedAt:"desc"}})));
const postSchema=z.object({title:z.string().trim().min(1).max(140),slug:z.string().regex(/^[a-z0-9]+(?:-[a-z0-9]+)*$/),summary:z.string().trim().min(1).max(320),body:z.string().min(1),publishedAt:z.coerce.date(),tags:z.union([z.string(),z.array(z.string())]).optional(),draft:z.union([z.boolean(),z.string()]).optional()});
app.post("/api/admin/posts",admin,async(req,res)=>{const parsed=postSchema.safeParse(req.body);if(!parsed.success)return res.status(400).json({error:parsed.error.flatten()});const d=parsed.data;const tags=Array.isArray(d.tags)?d.tags:String(d.tags||"").split(",").map(s=>s.trim()).filter(Boolean);const draft=d.draft===true||d.draft==="on"||d.draft==="true";const post=await prisma.blogPost.upsert({where:{slug:d.slug},update:{title:d.title,summary:d.summary,body:d.body,tags,published:!draft,publishedAt:d.publishedAt},create:{slug:d.slug,title:d.title,summary:d.summary,body:d.body,tags,published:!draft,publishedAt:d.publishedAt}});res.json(post)});
app.delete("/api/admin/posts/:slug",admin,async(req,res)=>{await prisma.blogPost.delete({where:{slug:req.params.slug}});res.status(204).end()});
app.get("/api/admin/media",admin,async(_req,res)=>res.json(await prisma.mediaItem.findMany({orderBy:{createdAt:"desc"}})));
app.delete("/api/admin/media/:id",admin,async(req,res)=>{await prisma.mediaItem.delete({where:{id:req.params.id}});res.status(204).end()});
app.get("/api/admin/facebook/process",admin,async(req,res)=>{const count=z.coerce.number().int().min(1).max(25).catch(1).parse(req.query.count);const cursor=z.coerce.number().int().min(0).catch(0).parse(req.query.cursor);res.json({count,cursor,posts:[],members:[],notice:"Upload the original Facebook export to enable import."})});
app.get("/api/admin/photos/connect",admin,(_req,res)=>res.status(501).send("Configure Google OAuth client credentials to connect Google Photos."));
app.get("/api/admin/photos/picker",admin,(_req,res)=>res.status(501).send("Google Photos Picker session is not configured."));
app.post("/api/admin/photos/import",admin,(_req,res)=>res.status(501).send("Google Photos Picker import is not configured."));
const filename=fileURLToPath(import.meta.url),dirname=path.dirname(filename);
if(process.env.NODE_ENV==="production"){app.use(express.static(path.resolve(dirname,"../dist")));app.get("*",(_req,res)=>res.sendFile(path.resolve(dirname,"../dist/index.html")))}
const port=Number(process.env.PORT||4000);app.listen(port,()=>console.log(`edmundo.com API listening on :${port}`));
