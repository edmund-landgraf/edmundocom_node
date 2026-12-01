import express from "express";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { z } from "zod";
import { prisma } from "./db";

const app = express();
app.use(express.json({limit:"32kb"}));
app.use(express.urlencoded({extended:false,limit:"32kb"}));

app.get("/api/health", async (_req,res) => {
  try { await prisma.$queryRaw`SELECT 1`; res.json({ok:true,database:"connected"}); }
  catch { res.status(503).json({ok:false,database:"unavailable"}); }
});
app.get("/api/posts", async (_req,res) => {
  const posts = await prisma.blogPost.findMany({where:{published:true},orderBy:{publishedAt:"desc"},select:{slug:true,title:true,summary:true,tags:true,publishedAt:true}});
  res.json(posts);
});
app.get("/api/posts/:slug", async (req,res) => {
  const post = await prisma.blogPost.findFirst({where:{slug:req.params.slug,published:true}});
  if(!post) return res.status(404).json({error:"Post not found"});
  res.json(post);
});
app.get("/api/media", async (_req,res) => res.json(await prisma.mediaItem.findMany({where:{published:true},orderBy:{createdAt:"desc"}})));
app.get("/api/links", async (_req,res) => res.json(await prisma.publicLink.findMany({where:{published:true},orderBy:{sortOrder:"asc"}})));

const contactSchema=z.object({name:z.string().trim().min(2).max(120),email:z.string().trim().email().max(254),subject:z.string().trim().min(2).max(180),message:z.string().trim().min(10).max(5000),website:z.string().max(0).optional(),captcha:z.string().regex(/^\d{1,3}$/)});
app.post("/api/contact", async (req,res) => {
  const parsed=contactSchema.safeParse(req.body);
  if(!parsed.success) return res.status(400).json({error:"Please check the form and try again."});
  const {name,email,subject,message}=parsed.data;
  await prisma.contactMessage.create({data:{name,email,subject,message}});
  res.status(201).json({ok:true,message:"Thanks. Your message has been received."});
});

const filename=fileURLToPath(import.meta.url);
const dirname=path.dirname(filename);
if(process.env.NODE_ENV==="production"){
  app.use(express.static(path.resolve(dirname,"../dist")));
  app.get("*",(_req,res)=>res.sendFile(path.resolve(dirname,"../dist/index.html")));
}
const port=Number(process.env.PORT||4000);
app.listen(port,()=>console.log(`edmundo.com API listening on :${port}`));
