import { PrismaClient } from "@prisma/client";
import { access, readFile } from "node:fs/promises";
import path from "node:path";
const prisma=new PrismaClient();
const posts=[
{slug:"rebuilding-edmundo",title:"Rebuilding edmundo.com",summary:"Starting fresh with Razor Pages, a personal structure, and room for notes, trips, activities, and media.",publishedAt:new Date("2026-05-02"),tags:["site","razor","personal"],body:"The site is moving from a placeholder into a real personal home base.\n\nThe goal is simple: keep a public place for notes, activities, trips, photos, videos, links, and small project records without turning the whole thing into a business brochure.\n\nBusiness work can still point to [unwhelm.net](https://unwhelm.net), but edmundo.com can stay looser and more personal.\n\n## What changed\n\n- The site now runs as an ASP.NET Core Razor Pages app.\n- The blog is its own reusable Razor Class Library.\n- Posts live as Markdown files so they can be edited, backed up, and moved easily."},
{slug:"what-belongs-here",title:"What belongs on a personal site?",summary:"A personal site can hold the small useful things that do not fit well on social media.",publishedAt:new Date("2026-05-02"),tags:["notes","personal"],body:"A personal site does not need to perform like a product page.\n\nIt can be a shelf. Some things are polished, some are notes, and some are there because they are useful to keep close.\n\n## Good candidates\n\n- Activities and current interests.\n- Trip notes and photo links.\n- Project records and build notes.\n- Public links that point to authenticated services when needed.\n- Thoughts that deserve more than a fleeting post."}
];
for(const p of posts)await prisma.blogPost.upsert({where:{slug:p.slug},update:p,create:{...p,published:true}});
const links=[
{title:"unwhelm.net",category:"Business",description:"Client-facing services and consulting information.",url:"https://unwhelm.net",sortOrder:1},
{title:"Shared albums",category:"Media",description:"Public albums can open directly; private ones will ask for sign-in.",url:"https://photos.google.com",sortOrder:2},
{title:"Shared documents",category:"Files",description:"Documents, lists, and plans can live behind normal Google authentication.",url:"https://drive.google.com",sortOrder:3},
{title:"Maps and places",category:"Travel",description:"Trip maps, saved places, routes, and public location lists.",url:"https://maps.google.com",sortOrder:4}];
for(const [i,l] of links.entries())await prisma.publicLink.upsert({where:{id:"seed-"+(i+1)},update:l,create:{...l,id:"seed-"+(i+1)}});
const metadata=JSON.parse(await readFile(path.resolve("Content/Photos/shared-media.json"),"utf8"));
for(const item of metadata){if(!item.localPath)continue;let mediaUrl=item.localPath;try{await access(path.resolve("public",mediaUrl.slice(1)))}catch{mediaUrl="https://raw.githubusercontent.com/edmund-landgraf/edmundocom2/main/wwwroot"+item.localPath}const media={title:item.title||path.basename(mediaUrl),description:item.description||null,mediaUrl,thumbnailUrl:mediaUrl,mimeType:item.mimeType||null,productUrl:item.productUrl||null,sortOrder:item.displayOrder||0,published:true};await prisma.mediaItem.upsert({where:{id:item.id},update:media,create:{id:item.id,...media}})}
await prisma.$disconnect();
