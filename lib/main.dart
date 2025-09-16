import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'imbric.dart';
import 'user.dart';

void main() async{
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  User().loadFromData(prefs);
  runApp(const MyApp());
}

var routePages = {
      '/' : (BuildContext context) => MyHomePage(title: 'PortesCCCO'),
      SettingsPage.routeName: (BuildContext context) => SettingsPage(),
    };

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PortesCCCO',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color.fromARGB(255, 214, 214, 214)),
      ),
      routes: routePages,
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  List<Piece> pieces = [Piece(User().isMeter ? 1.0 : 40, User().isMeter ? 1.0 : 40, false, 10, isMeter: User().isMeter, number: 1)];
  Camion? camion;
  double _currentScale = 1.0;
  bool computing = false;
  double progressDeep = 0;

  static int currentId = 1;
  bool fullscreen = false;

  final TransformationController _controller = TransformationController();

  void calculate() async{
    List<Piece> palettes = pieces.map((p) => p.clone(true)).toList();
    Imbric.sortPieces(palettes);
    Camion? c = await Imbric.bestFit(FitParameters(Camion(), palettes));
    setState(() {
      camion = c;
    });
  }

  Future<void> doSomething() async {
    computing = true;

    List<Piece> palettes = pieces.map((p) => p.clone(true)).toList();
    Imbric.sortPieces(palettes);
    setState(() {camion = null;});

    final nbIt = 10 * palettes.fold(0, (res, p) => res + p.number);

    for (int i = 0; i <= nbIt; i++) {
      if(!computing){
        return;
      }
      Camion? c = await compute<FitParameters, Camion?>(Imbric.bestFit, FitParameters(Camion(), palettes, camion?.getScore() ?? double.infinity));
      setState(() {
        progressDeep = i.toDouble() / max(1,nbIt);
        if(c != null){ camion = c; }

        if(camion == null){ computing = false;}
      });
    }
  computing = false;
  }

  @override
  void initState(){
    super.initState();

    calculate();
    _controller.value = Matrix4.identity();

    _controller.addListener(() {
      final scale = _controller.value.getMaxScaleOnAxis();
      setState(() {
        _currentScale = scale;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: GestureDetector(child : Text(widget.title), onTap: (){ScaffoldMessenger.of(context).showSnackBar(SnackBar(duration: Duration(seconds: 2),
                content: Text("version 1.0"),
              ));},),
      ),
      body: Center( child: 
        OrientationBuilder(
          builder: (context, orientation) {
            final card = Card(
                      child: 
                      Padding(
                        padding: EdgeInsets.all(0.0),
                        child :
                          SingleChildScrollView(
                          child:
                          DataTable(
                            columnSpacing: 8.0,
                            columns: [
                              DataColumn(label: Center(child: Text('Largeur'), )),
                              DataColumn(label: Center(child: Text('Longueur'))),
                              DataColumn(label: Center(child: Text('    '))),
                              DataColumn(label: Center(child: Text('Nb'))),
                              DataColumn(label: Center(child: Text('Id'))),
                              //DataColumn(label: Center(child: Text('Tournable'))),
                              DataColumn(label: Center(child: IconButton(onPressed: (){setState(() {
                                pieces.add(Piece(User().isMeter ? 1.0 : 40, User().isMeter ? 1.0 : 40, false, ++currentId, isMeter: User().isMeter, number: 1));
                              });}, icon: Icon(Icons.add)))),
                            ],
                            rows: List.generate(pieces.length, (index) => DataRow(
                              cells: [
                                DataCell(Center(child: TextFormField(initialValue: pieces[index].dx.toString(), onChanged: (value) => pieces[index].dx = double.tryParse(value) ?? 0, textAlign: TextAlign.center,))),
                                DataCell(Center(child: TextFormField(initialValue: pieces[index].dy.toString(), onChanged: (value) => pieces[index].dy = double.tryParse(value) ?? 0, textAlign: TextAlign.center,))),
                                DataCell(Center(child: DropdownButton<String>(items: ["m", "\""].map<DropdownMenuItem<String>>((String value) {
                                  return DropdownMenuItem<String>(value: value, child: Text(value));
                                }).toList(), value: ["m", "\""][pieces[index].isMeter ? 0 : 1], onChanged: (String? value){setState((){pieces[index].isMeter = value! == "m";});}))),
                                DataCell(Center(child: TextFormField(initialValue: pieces[index].number.toString(), onChanged: (value) => pieces[index].number = int.tryParse(value) ?? 1, textAlign: TextAlign.center,))),
                                DataCell(Center(child: Text(pieces[index].id.toString()))),
                                //DataCell(Center(child: Checkbox(value: pieces[index].isTransposable, onChanged:(value) => setState(() {
                                //  pieces[index].isTransposable = value!;
                                //}),))),
                                DataCell(Center(child: IconButton(icon: Icon(Icons.delete), onPressed:() => setState(() {
                                  pieces.removeAt(index);
                                }),))),
                              ],
                            )
                            ),
                          )
                        )
                      )
                  );
            return Flex( 
            direction: orientation == Orientation.portrait ? Axis.vertical : Axis.horizontal,
            children: [ Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[fullscreen ? SizedBox() : (orientation == Orientation.portrait ? SizedBox(height: 270,
                width: null,
                child: card) : Expanded(child: SizedBox( width: null, child: card)))
                ],
                ),
                Expanded(child:
                Column(children: [
                  SizedBox(
                  width: 300,
                  height: 72,
                  child: Card(
                      margin: EdgeInsets.all(0),
                      child: 
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children:[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 20,
                        children: [
                          Row(
                          children: [
                          Text("Efficacité:"),
                          Text(" ${(camion?.calculEfficiency(false) ?? 0).toStringAsFixed(0)}%", style: TextStyle(color: const Color.fromARGB(255, 75, 55, 148)),),
                          Text(" (${(camion?.calculEfficiency(true) ?? 0).toStringAsFixed(0)}%)", style: TextStyle(color: Colors.red),),]),
                          Text("Nb de tile: ${camion == null ? 0 : camion!.nbTile + 1 }"),
                        ]),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: 20,
                          children: [
                          ElevatedButton(
                            onPressed: (){
                            //calculate();
                            if(computing){
                              setState(() {
                                computing = false;
                              });
                            }else{
                            doSomething();
                            }
                          }, child: computing ? Row(children: [const Text("Stop"), SizedBox(width: 20), SizedBox(width: 20, height: 20,child: CircularProgressIndicator(value: progressDeep,))],) : const Text( "Calculer")),
                          IconButton(onPressed: (){setState(() {
                            fullscreen = !fullscreen;
                          });}, icon: Icon(Icons.fullscreen)),
                          IconButton(onPressed: (){Navigator.pushNamed(context, SettingsPage.routeName, ).then((res) {if(res != null && res as bool) {calculate();}});}, icon: Icon(Icons.settings)),
                        ],
                      ),
                      ])
                    )
                  ),  
                Expanded(
                  child:
                Padding(
                  padding: EdgeInsets.all(4.0),
                  child:
                  (camion == null ? (computing ? Column(children: [SizedBox(width: 100, height: 100, child: CircularProgressIndicator())]) : Text("Impossible de tout faire rentrer !")) :
                  InteractiveViewer(
                    transformationController: _controller,
                    boundaryMargin: EdgeInsets.only(left: 200, right: 200, top: 100, bottom: camion!.nbTile*camion!.dy * 100),
                    minScale: 0.01,
                    maxScale: 50.0,
                    child: 
                    CustomPaint(
                        size: Size.infinite,
                        painter: MyPainter(camion!, _currentScale),
                    )
                  ))
                )
                ),
                ])
                )
              ],
            );
            } )
          ),
    );
  }
}

class MyPainter extends CustomPainter {
  final Camion camion;
  final double scale;

  MyPainter(this.camion, this.scale);

  @override
  void paint(Canvas canvas, Size size) {
    camion.draw(canvas, scale, size);
  }

  @override
  bool shouldRepaint(covariant MyPainter oldDelegate) {
    return oldDelegate.camion != camion || oldDelegate.scale != scale;
  }
}
