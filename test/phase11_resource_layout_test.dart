import 'package:camp_connect_v2/backend/academic_catalog.dart';
import 'package:camp_connect_v2/features/academic_selectors.dart';
import 'package:camp_connect_v2/features/resource_presentation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main(){
  testWidgets('resource metadata and academic selectors reflow with enlarged text', (tester) async {
    for(final scenario in [(320.0,2.0),(900.0,1.0)]){
      await tester.binding.setSurfaceSize(Size(scenario.$1,1400));
      addTearDown(()=>tester.binding.setSurfaceSize(null));
      var opened=false;
      await tester.pumpWidget(MaterialApp(home:MediaQuery(data:MediaQueryData(textScaler:TextScaler.linear(scenario.$2)),
        child:Scaffold(body:SingleChildScrollView(child:Column(children:[
          ResourceLibraryCard(data:const {'title':'Research methods','format':'pdf','fileAvailable':true,'bytes':1500000,'semester':4,'saved':true},onOpen:()=>opened=true),
          ResourceLibraryCard(data:const {'title':'Earlier reading'},onOpen:(){}),
          AcademicSelectors(value:const AcademicSelection(),onChanged:(_){},withCourse:true,resourceLayout:true),
        ]))))));
      expect(find.textContaining('1.5 MB'),findsOneWidget);
      expect(find.textContaining('File unavailable'),findsOneWidget);
      expect(find.text('Subject / Course'),findsOneWidget);
      final department=tester.getTopLeft(find.text('Department')), program=tester.getTopLeft(find.text('Degree program'));
      if(scenario.$2==2){expect(program.dy,greaterThan(department.dy));}else{expect(program.dy,department.dy);}
      await tester.tap(find.text('Research methods'));
      expect(opened,true);
      expect(tester.takeException(),isNull);
    }
  });
}
