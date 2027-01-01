import 'package:flutter/material.dart';
/// Kazumi screenshot rail: search pill at top, destinations at bottom,
/// selected item in a pale-blue capsule. Used on phone and desktop alike.
class SideNav extends StatelessWidget {
  const SideNav({super.key,required this.index,required this.onChanged,required this.onSearch,this.showSources=false});
  final int index; final ValueChanged<int> onChanged; final VoidCallback onSearch; final bool showSources;
  @override Widget build(BuildContext context){
    final items=<({IconData icon,IconData sel,String label,int page})>[
      (icon:Icons.home_outlined,sel:Icons.home,label:'推荐',page:0),
      (icon:Icons.trending_up,sel:Icons.trending_up,label:'排名',page:2),
      (icon:Icons.favorite_border,sel:Icons.favorite,label:'收藏',page:3),
      if(showSources)(icon:Icons.extension_outlined,sel:Icons.extension,label:'扩展源',page:4),
      (icon:Icons.settings_outlined,sel:Icons.settings,label:'',page:showSources?5:4),
    ];
    final scheme=Theme.of(context).colorScheme; final dark=Theme.of(context).brightness==Brightness.dark;
    return Container(width:72,color:dark?const Color(0xFF141A17):const Color(0xFFF1F3F9),child:SafeArea(child:Column(children:[
      const SizedBox(height:12),
      InkWell(onTap:onSearch,borderRadius:BorderRadius.circular(16),child:Container(width:52,height:52,decoration:BoxDecoration(color:index==1?scheme.secondaryContainer:scheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(16)),child:Icon(Icons.search,color:scheme.onSecondaryContainer))),
      const Spacer(),
      for(final it in items) Padding(padding:const EdgeInsets.only(bottom:10),child:InkWell(onTap:()=>onChanged(it.page),borderRadius:BorderRadius.circular(18),child:Column(mainAxisSize:MainAxisSize.min,children:[
        Container(width:54,height:34,decoration:BoxDecoration(color:index==it.page?scheme.secondaryContainer:Colors.transparent,borderRadius:BorderRadius.circular(18)),child:Icon(index==it.page?it.sel:it.icon,size:23,color:scheme.onSurfaceVariant)),
        if(it.label.isNotEmpty) Text(it.label,style:TextStyle(fontSize:11,color:scheme.onSurfaceVariant)),
      ]))),
      const SizedBox(height:8),
    ])));
  }
}
