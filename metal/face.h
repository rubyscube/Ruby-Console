// 86 x 72 pt. Print the scale once at 3x. No bitmap work in the frame callback.
static id<MTLTexture> artwork(id<MTLDevice> device){
 constexpr int k=3,W=86*8*k,H=72*9*k;
 auto rep=[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:nullptr pixelsWide:W pixelsHigh:H bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:4*W bitsPerPixel:32];
 [NSGraphicsContext saveGraphicsState];
 NSGraphicsContext *g=[NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
 [NSGraphicsContext setCurrentContext:g];
 CGContextRef ctx=g.CGContext;CGContextScaleCTM(ctx,k,k);
 for(int i=0;i<66;i++){
  CGContextSaveGState(ctx);CGContextTranslateCTM(ctx,86*(i%8),72*(8-i/8));
  auto colour=[](int c){return [NSColor colorWithDeviceRed:((c>>16)&255)/255. green:((c>>8)&255)/255. blue:(c&255)/255. alpha:1];};
  auto text=[&](NSString *s,double x,double y,double size,int c,CGFloat w){
   NSDictionary *a=@{NSFontAttributeName:[NSFont systemFontOfSize:size weight:w],NSForegroundColorAttributeName:colour(c)};
   NSSize sz=[s sizeWithAttributes:a];[s drawAtPoint:NSMakePoint(x-sz.width/2,72-y-sz.height/2) withAttributes:a];
  };
  auto angle=[](double level){return -.817+1.637*level/1.412538;};
  auto line=[&](double a,double r,double b,double t,double l,int c){
   CGContextSetStrokeColorWithColor(ctx,colour(c).CGColor);CGContextSetLineWidth(ctx,l);
   CGContextMoveToPoint(ctx,43+r*sin(a),13+r*cos(a));CGContextAddLineToPoint(ctx,43+t*sin(b),13+t*cos(b));CGContextStrokePath(ctx);
  };
  const int ink=0x322018,red=0xaf271c;
  for(int j=0;j<120;j++){
   double v=1.412538*j/120.;
   line(angle(v),36,angle(v+.012),36,v<1?.75:1.8,v<1?ink:red);
   if(v<1)line(angle(v),32.7,angle(v+.012),32.7,.38,ink);
  }
  for(int j=0;j<=10;j++)line(angle(.1*j),32.7,angle(.1*j),j%5==0?30.6:31.5,.42,ink);
  for(int j:{-20,-10,-7,-5,-4,-3,-2,-1,0,1,2,3}){
   int c=j>=0?red:ink;double a=angle(pow(10.,j/20.));
   line(a,35.8,a,39.3,j==0?.95:.59,c);
   if(j==-7||j==-4||j==-2||j==1)continue;
   text([NSString stringWithFormat:@"%d",abs(j)],43+43*sin(a),59-43*cos(a),j==0?6.7:5.9,c,NSFontWeightBold);
  }
  text(@"−",14.4,37,7,ink,NSFontWeightBold);text(@"+",72,37,7,red,NSFontWeightBold);
  text(@"VU",43,39,8.4,ink,NSFontWeightHeavy);
  if(i<2)text(i?@"STEREO R":@"STEREO L",43,60,7.4,0xd3c8b6,NSFontWeightSemibold);
  else{
   text(@"TRK",35,57.8,4.9,0xbfb7aa,NSFontWeightSemibold);
   text(@"PGM",35,63,4.9,0xbfb7aa,NSFontWeightSemibold);
   text([NSString stringWithFormat:@"%d",i-1],50,60,11.2,0xe1dacd,NSFontWeightMedium);
  }
  CGContextRestoreGState(ctx);
 }
 [NSGraphicsContext restoreGraphicsState];
 auto desc=[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA8Unorm width:W height:H mipmapped:YES];
 id<MTLTexture> tx=[device newTextureWithDescriptor:desc];
 [tx replaceRegion:MTLRegionMake2D(0,0,W,H) mipmapLevel:0 withBytes:rep.bitmapData bytesPerRow:rep.bytesPerRow];
 id<MTLCommandBuffer> cm=[[device newCommandQueue] commandBuffer];id<MTLBlitCommandEncoder> enc=[cm blitCommandEncoder];[enc generateMipmapsForTexture:tx];[enc endEncoding];[cm commit];
 return tx;
}
