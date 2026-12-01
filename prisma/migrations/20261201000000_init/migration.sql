CREATE TABLE "BlogPost" (
 "id" TEXT NOT NULL,"slug" TEXT NOT NULL,"title" TEXT NOT NULL,"summary" TEXT NOT NULL,"body" TEXT NOT NULL,"tags" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],"published" BOOLEAN NOT NULL DEFAULT false,"publishedAt" TIMESTAMP(3),"createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,"updatedAt" TIMESTAMP(3) NOT NULL,CONSTRAINT "BlogPost_pkey" PRIMARY KEY ("id"));
CREATE UNIQUE INDEX "BlogPost_slug_key" ON "BlogPost"("slug");
CREATE INDEX "BlogPost_published_publishedAt_idx" ON "BlogPost"("published","publishedAt");
CREATE TABLE "MediaItem" (
 "id" TEXT NOT NULL,"title" TEXT NOT NULL,"description" TEXT,"mediaUrl" TEXT NOT NULL,"thumbnailUrl" TEXT,"mimeType" TEXT,"productUrl" TEXT,"sortOrder" INTEGER NOT NULL DEFAULT 0,"published" BOOLEAN NOT NULL DEFAULT false,"createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,CONSTRAINT "MediaItem_pkey" PRIMARY KEY ("id"));
CREATE INDEX "MediaItem_published_createdAt_idx" ON "MediaItem"("published","createdAt");
CREATE TABLE "PublicLink" (
 "id" TEXT NOT NULL,"title" TEXT NOT NULL,"category" TEXT NOT NULL,"description" TEXT NOT NULL,"url" TEXT NOT NULL,"sortOrder" INTEGER NOT NULL DEFAULT 0,"published" BOOLEAN NOT NULL DEFAULT true,CONSTRAINT "PublicLink_pkey" PRIMARY KEY ("id"));
CREATE TABLE "ContactMessage" (
 "id" TEXT NOT NULL,"name" TEXT NOT NULL,"email" TEXT NOT NULL,"subject" TEXT NOT NULL,"message" TEXT NOT NULL,"createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,"handled" BOOLEAN NOT NULL DEFAULT false,CONSTRAINT "ContactMessage_pkey" PRIMARY KEY ("id"));
CREATE INDEX "ContactMessage_createdAt_idx" ON "ContactMessage"("createdAt");
CREATE TABLE "FacebookImportPost" (
 "id" TEXT NOT NULL,"sourceId" TEXT NOT NULL,"authorName" TEXT NOT NULL,"authorFacebookId" TEXT,"text" TEXT NOT NULL,"postedAt" TIMESTAMP(3),"responseCount" INTEGER,"comments" JSONB NOT NULL DEFAULT '[]',"createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,CONSTRAINT "FacebookImportPost_pkey" PRIMARY KEY ("id"));
CREATE UNIQUE INDEX "FacebookImportPost_sourceId_key" ON "FacebookImportPost"("sourceId");
CREATE INDEX "FacebookImportPost_postedAt_idx" ON "FacebookImportPost"("postedAt");
CREATE TABLE "FacebookMember" (
 "id" TEXT NOT NULL,"memberName" TEXT NOT NULL,"facebookId" TEXT,"homeLocation" TEXT,"homeMountains" JSONB NOT NULL DEFAULT '[]',"skills" JSONB NOT NULL DEFAULT '[]',"interests" JSONB NOT NULL DEFAULT '[]',"beliefs" JSONB NOT NULL DEFAULT '[]',"sourcePostId" TEXT,"sourceCommentText" TEXT,"updatedAt" TIMESTAMP(3) NOT NULL,CONSTRAINT "FacebookMember_pkey" PRIMARY KEY ("id"));
CREATE UNIQUE INDEX "FacebookMember_facebookId_key" ON "FacebookMember"("facebookId");
CREATE INDEX "FacebookMember_memberName_idx" ON "FacebookMember"("memberName");
