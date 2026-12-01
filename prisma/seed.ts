import { PrismaClient } from "@prisma/client";
const prisma = new PrismaClient();
const posts = [
  {slug:"rebuilding-edmundo",title:"Rebuilding edmundo.com",summary:"Starting fresh with a personal structure and room for notes, trips, activities, and media.",publishedAt:new Date("2026-05-02"),tags:["site","personal"],body:"The site is moving from a placeholder into a real personal home base.\n\nThe goal is simple: keep a public place for notes, activities, trips, photos, videos, links, and small project records without turning the whole thing into a business brochure.\n\nBusiness work can still point to [unwhelm.net](https://unwhelm.net), but edmundo.com can stay looser and more personal.\n\n## What changed\n\n- The app now uses React, Express, Prisma, and PostgreSQL.\n- The blog is backed by structured content and can be edited through an admin workflow.\n- The public pages are organized around the things worth keeping close."},
  {slug:"what-belongs-here",title:"What belongs on a personal site?",summary:"A personal site can hold the small useful things that do not fit well on social media.",publishedAt:new Date("2026-05-02"),tags:["notes","personal"],body:"A personal site does not need to perform like a product page.\n\nIt can be a shelf. Some things are polished, some are notes, and some are there because they are useful to keep close.\n\n## Good candidates\n\n- Activities and current interests.\n- Trip notes and photo links.\n- Project records and build notes.\n- Public links that point to authenticated services when needed.\n- Thoughts that deserve more than a fleeting post."}
];
for(const post of posts) await prisma.blogPost.upsert({where:{slug:post.slug},update:post,create:{...post,published:true}});
const links=[
 {title:"unwhelm.net",category:"Business",description:"Client-facing services and consulting information.",url:"https://unwhelm.net",sortOrder:1},
 {title:"Shared albums",category:"Media",description:"Public albums can open directly; private ones ask for sign-in.",url:"https://photos.google.com",sortOrder:2},
 {title:"Shared documents",category:"Files",description:"Documents, lists, and plans behind Google authentication.",url:"https://drive.google.com",sortOrder:3},
 {title:"Maps and places",category:"Travel",description:"Trip maps, saved places, routes, and public location lists.",url:"https://maps.google.com",sortOrder:4}
];
for(const link of links) await prisma.publicLink.upsert({where:{id:"seed-"+link.sortOrder},update:link,create:{...link,id:"seed-"+link.sortOrder}});
await prisma.$disconnect();
