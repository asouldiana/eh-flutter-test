import 'package:flutter/material.dart';
import '../models/gallery.dart';
import '../services/storage_service.dart';
class GalleryCard extends StatelessWidget {
  const GalleryCard({super.key, required this.gallery, required this.onTap});
  final Gallery gallery; final VoidCallback onTap;
  @override Widget build(BuildContext context)=>InkWell(onTap:onTap,borderRadius:BorderRadius.circular(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Expanded(child:ClipRRect(borderRadius:BorderRadius.circular(12),child:gallery.coverUrl.isEmpty?const ColoredBox(color:Theme.of(context).colorScheme.surfaceContainerHighest,child:Center(child:Icon(Icons.image_not_supported,size:40))):Image.network(gallery.coverUrl,fit:BoxFit.cover,width:double.infinity,headers:{if(StorageService.instance.cookie.isNotEmpty)'Cookie':StorageService.instance.cookie},errorBuilder:(_,__,___)=>const ColoredBox(color:Theme.of(context).colorScheme.surfaceContainerHighest,child:Center(child:Icon(Icons.broken_image,size:40)))))),
    const SizedBox(height:8),
    Text(gallery.title,maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:14,height:1.3,color:Theme.of(context).colorScheme.onSurface)),
    if(MediaQuery.sizeOf(context).width>=600&&(gallery.category.isNotEmpty||gallery.pages>0)) Text([if(gallery.category.isNotEmpty)gallery.category,if(gallery.pages>0)'${gallery.pages} 页'].join(' · '),maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:11,color:Theme.of(context).colorScheme.onSurfaceVariant)),
  ]));
}
