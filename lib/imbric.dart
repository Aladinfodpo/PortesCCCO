import 'dart:async';
import 'dart:math';
//import 'package:collection/collection.dart';
import 'package:flutter/material.dart';

import 'user.dart';


const eps = 0.0001;
const zoom = 100.0;

class Box{
  double x, y, dx, dy;

  Box(this.x, this.y, this.dx, this.dy);

  double getArea() { return dx * dy; }

  bool intersects(Box other){
    return !(other.x + eps >= (x+dx) ||
      (other.x+other.dx) <= x + eps ||
      other.y + eps >= (y+dy) ||
      (other.y+other.dy) <= y + eps);
  }

  double getOut(double dim) { return User().isMeter ? dim : dim * 39.37; }
  String getOutString(double dim, {int precision = 2}) { return "${getOut(dim).toStringAsFixed(precision)} ${User().isMeter ? "m" : "\""}"; }

  @override
  String toString(){
    return "x: $x y: $y dx: $dx dy: $dy";
  }

  double getLengthContact(Box other){
    double axMin = x;
    double ayMin = y;
    double axMax = x + dx;
    double ayMax = y + dy;

    double bxMin = other.x;
    double byMin = other.y;
    double bxMax = other.x + other.dx;
    double byMax = other.y + other.dy;

    if (axMax == bxMin || bxMax == axMin){
      return max(0, min(ayMax, byMax) - max(ayMin, byMin));
    }

    if (ayMax == byMin || byMax == ayMin){
      return max(0, min(axMax, bxMax) - max(axMin, bxMin));
    }

    return 0;
  }

  bool hasRoomFor(double inDx, double inDy){
    return dx + eps >= inDx && dy + eps >= inDy;
  }

  bool isFitting(Piece p){
    if(!hasRoomFor(p.dx, p.dy)){
      if(p.isTransposable && hasRoomFor(p.dy, p.dx)){
          p.transpose();
      }else{
          return false;
      }
    }

    return true;
  }

  void draw(Canvas canvas, double scale){
    Paint redPainter = Paint();
    redPainter.style = PaintingStyle.stroke;
    redPainter.color = Colors.red;
    redPainter.strokeWidth = 3.0;
    canvas.drawRect(Rect.fromLTWH(x*zoom, y*zoom, dx*zoom, dy*zoom), redPainter);
  }

}

class Piece extends Box{
    int id;
    bool isTransposable;
    bool isMeter = true;
    int number;

    Piece(double inDx, double inDy, this.isTransposable, this.id, {this.isMeter = true, this.number = 0}): super(0,0, isTransposable ? max(inDx, inDy) : inDx, isTransposable ? min(inDx, inDy) : inDy);

    Piece clone([bool applyUnit = false]){
      return Piece((applyUnit && !isMeter) ? dx / 39.37: dx , (applyUnit && !isMeter) ? dy / 39.37: dy, isTransposable, id, isMeter: isMeter, number: number);
    }

    @override
    String toString(){
      return "${super.toString()} number: $number";
    }

    void transpose(){
      final buff = dx;
      dx = dy;
      dy = buff;
    }

    @override
    void draw(Canvas canvas, double scale){
      Paint darkPainter = Paint();
      darkPainter.style = PaintingStyle.stroke;
      darkPainter.strokeWidth = 3.0/sqrt(scale);
      canvas.drawRect(Rect.fromLTWH(x*zoom, y*zoom, dx*zoom, dy*zoom), darkPainter);
      final textPainter = TextPainter(
        text: TextSpan(
          text: id.toString(),
          style: TextStyle(
            color: Colors.black,
            fontSize: 16* min(dx, dy),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(canvas,Offset((x + dx * 0.5)*zoom - textPainter.width*0.5, (y + dy * 0.5)*zoom - textPainter.height*0.5));

      if(dx * zoom * scale > 100 && dy * zoom * scale > 100){
        final textDx = TextPainter(
        text: TextSpan(
          text: getOutString(dx),
          style: TextStyle(
            color: Colors.black,
            fontSize: 16* min(dx, dy),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textDx.paint(canvas, Offset((x + dx * 0.5) * zoom - textDx.width * 0.5, y * zoom + textDx.height * 0.1));

      final textDy = TextPainter(
        text: TextSpan(
          text: getOutString(dy),
          style: TextStyle(
            color: Colors.black,
            fontSize: 16* min(dx, dy),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      
      Offset offset = Offset((x + dx) * zoom , (y + dy * 0.5) * zoom);
      canvas.save();
      canvas.translate(offset.dx, offset.dy);
      canvas.rotate(pi/2);
      final textOffset = Offset(-textDy.width / 2, textDy.height/2 );
      textDy.paint(canvas,textOffset); 
      canvas.restore();
      }
    }
}
class Chutes extends Box{
  List<Box> boxesVides = [];//Not needed
  List<Piece> pieces = [];
  double perimetre = 0.0;
  double longueur = 0.0;

  Chutes(int nbTile, double dx, double dy) : super(0, dy*nbTile, dx, dy);

  double getPieceArea(){
    return pieces.fold(0.0, (a, b) => a+b.getArea());
  }

  double getEmptyArea(){
    return getArea() - getPieceArea();
  }

  void addBox(Box inBox){
    boxesVides.add(inBox);
  }

  void removeBox(int index){
    boxesVides.removeAt(index);
  }

  int getIndexBoxThat(bool Function(Box) inPredicat){
    return boxesVides.indexWhere(inPredicat);
  }

  Box getBox(int index){
    return boxesVides[index];
  }

  void addPiece(Piece inP){
    pieces.add(inP);
    perimetre += 2*(inP.dx + inP.dy - getLengthContact(inP) - pieces.fold(0.0, (res, p)=>res+p.getLengthContact(inP)));
    longueur = max(longueur, inP.y+inP.dy-y);
  }

  double getCompactness(){
    return perimetre != 0 ? 4*pi*getEmptyArea()/perimetre/perimetre : 0;
  }

  bool pieceIsFitting(Piece inPiece){
    if(inPiece.x + inPiece.dx > dx + eps || inPiece.y + inPiece.dy > dy + eps ){
        return false;
    }

    for(var piece in pieces){
      if(piece.intersects(inPiece)){
        return false;
      }
    }

    return true;
  }

  @override
  String toString(){
    String res = "${super.toString()}\nPieces:\n";
    for (var p in pieces){  res += "$p\n"; }
    return res;
  }

  @override
  void draw(Canvas canvas, double scale){
    final redPainter = Paint();
    redPainter.style = PaintingStyle.stroke;
    redPainter.strokeWidth = 3.0/sqrt(scale);
    redPainter.color = Colors.red;

    canvas.drawRect(Rect.fromLTWH(x*zoom, y*zoom, dx*zoom, dy*zoom), redPainter);

    for (var p in pieces){ p.draw(canvas, scale); }
    //for (var b in boxes){ b.draw(canvas, scale); }

    final textPainterDy = TextPainter(
      text: TextSpan(
        text: getOutString(dy),
        style: TextStyle(
          color: Colors.red,
          fontSize: 16,
        ),
      ),
        textDirection: TextDirection.ltr,
    )..layout();
    Offset offset = Offset(10.0 +(x + dx) * zoom + textPainterDy.height*0.1, (y+dy*0.5) * zoom);
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.rotate(pi/2);
    final textOffset = Offset(-textPainterDy.width / 2, -textPainterDy.height / 2);
    textPainterDy.paint(canvas,textOffset); 
    canvas.restore();
  }

}

class Camion{
    double dx, dy;
    int nbTile = 0;
    List<Box> boxes = [];
    List<Chutes> chutes = [];

    double getOut(double dim) { return User().isMeter ? dim : dim * 39.37; }
    String getOutString(double dim, {int precision = 2}) { return "${getOut(dim).toStringAsFixed(precision)} ${User().isMeter ? "m" : "\""}"; }

    double getScore(){
      return chutes.fold(30.0*nbTile + 4*chutes.last.longueur/dy, (res, c) => res - User().ratioEC * c.getCompactness());
    }

    int getNbPiece(){
      return chutes.fold(0, (res, c) => res + c.pieces.length);
    }

    Camion getBetter(Camion other){
      return getScore() <= other.getScore() ? this : other;
    }

    Camion({this.dx = 0, this.dy = 0}){
      dx = (dx == 0) ? User().largeur : dx;
      dy = (dy == 0) ? User().longueur : dy;
      boxes.add(Box(0, 0, dx, dy));
      chutes.add(Chutes(nbTile, dx, dy));
    }

    double calculEfficiency(bool total){
      final area = chutes.fold(0.0, (res, c) => res + c.getPieceArea());
      return area / (dx * (dy * nbTile + (total ? dy : (chutes.last.longueur == 0 ? 1 : chutes.last.longueur)))) * 100;
    }

    @override
    String toString(){
      String res = "dx: $dx dy: $dy tile: $nbTile\n";
      for (var c in chutes){  res += "$c"; }
      return res;
    }

    void draw(Canvas canvas, double scale, Size size){
      canvas.translate(size.width*0.5-dx*zoom*0.5-5, size.height*0.5-dy*zoom*0.5-5);

      if(chutes[0].pieces.isEmpty){
        final textPainter = TextPainter(
        text: TextSpan(
          text: chutes[0].pieces.isEmpty ? "Ajouter des palettes pour calculer" : "Impossible de faire tout rentrer",
          style: TextStyle(
            color: Colors.black,
            fontSize: 16,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(canvas,Offset(20, 200));        
      }else{
        final textPainter = TextPainter(
          text: TextSpan(
            text: getOutString(dx),
            style: TextStyle(
              color: Colors.red,
              fontSize: 16,
            ),
          ),
            textDirection: TextDirection.ltr,
        )..layout();
        textPainter.paint(canvas,Offset(dx * 0.5 * zoom - textPainter.width * 0.5, -textPainter.height * 1.2)); 
        
        for (var c in chutes) {
          c.draw(canvas, scale);
        }

        final redPainter = Paint();
        redPainter.style = PaintingStyle.stroke;
        redPainter.strokeWidth = 3.0/sqrt(scale);
        redPainter.color = const Color.fromARGB(255, 75, 55, 148);

        if(chutes.last.longueur < dy - eps){
          canvas.drawLine(Offset(0, chutes.last.y +chutes.last.longueur)* zoom,Offset(dx, chutes.last.y + chutes.last.longueur)* zoom, redPainter);
        }
      }
    }
}

class FitParameters{
  Camion c;
  List<Piece> inPieces;
  double currentScore;
  
  FitParameters(this.c, this.inPieces, [this.currentScore = double.infinity]);
}

class Imbric{
    static Camion? fit(Camion c, List<Piece> inPieces, bool randomize){
      //Tant qu'il reste des pièces a poser
      while(inPieces.isNotEmpty){

          //Si il n'y a plus de place
          if(c.boxes.isEmpty){ 
            if(c.chutes[c.nbTile].pieces.isEmpty){
              return null;
            }

            //Exhaustif search in chutes
            bool foundOne = false;
            for(var box in c.chutes[c.nbTile].pieces){
              if(foundOne){break;}

              for(Offset o in [Offset(box.x + box.dx, box.y), Offset(box.x, box.y+box.dy)]){
                if(foundOne){break;}

                for(var piece in inPieces){
                  if(foundOne){break;}

                  Piece newPiece = piece.clone();
                  newPiece.x = o.dx;
                  newPiece.y = o.dy;

                  if(c.chutes[c.nbTile].pieceIsFitting(newPiece)){
                    c.boxes.add(Box(newPiece.x, newPiece.y, newPiece.dx, newPiece.dy));
                    foundOne = true;
                  }
                }
              }
            }

            if(!foundOne){
              c.chutes.add(Chutes(++c.nbTile, c.dx, c.dy));
              c.boxes.add(Box(0, c.nbTile*c.dy, c.dx, c.dy));
            }
          }

          List<int> listIndex = [];
          List<double> listOccupency = [];
          double pcf = 0.0;
          listIndex.add(inPieces.indexWhere((Piece p){return c.boxes[0].isFitting(p);}));
          listOccupency.add(listIndex.last == -1 ? c.boxes[0].getArea() : inPieces[listIndex.last].getArea());
          pcf += listOccupency.last;

          while (listIndex.last != -1){
            int index = inPieces.sublist(1+listIndex.last).indexWhere((Piece p){return c.boxes[0].isFitting(p);});
            listIndex.add(index == -1 ? -1 : 1 + listIndex.last + index);
            listOccupency.add(index == -1 ? (1.0 - c.boxes[0].getArea() / c.dx / c.dy)*c.boxes[0].getArea() : inPieces[listIndex.last].getArea());
            pcf += listOccupency.last;
          }

          var index = listIndex.first;
          if(randomize){
            final random = Random().nextDouble()*pcf;
            for(int i = 0; i < listIndex.length; i++){
              pcf -= listOccupency[i];
              if(pcf <= random){
                index = listIndex[i];
                break;
              }
            }
          }

          if(index >= 0){
              final itPiece = inPieces[index].clone();

              //On place la piece en haut a gauche
              itPiece.x = c.boxes[0].x;
              itPiece.y = c.boxes[0].y;
              c.chutes[c.nbTile].addPiece(itPiece);

              //On ajoute les boites
              final ddx = c.boxes[0].dx - itPiece.dx;
              final ddy = c.boxes[0].dy - itPiece.dy;

              if(ddy > 0){
                  c.boxes.insert(1, Box(c.boxes[0].x, c.boxes[0].y + itPiece.dy, c.boxes[0].dx, ddy));
              }
              if (ddx > 0) {
                  final newBox = Box(c.boxes[0].x + itPiece.dx, c.boxes[0].y, ddx, itPiece.dy);

                  //On cherche si il existe une box vide en dessous
                  final indexE = c.chutes[c.nbTile].getIndexBoxThat((Box b){return (newBox.x - b.x).abs() <= eps && (newBox.dx - b.dx).abs() <= eps && (newBox.y - (b.y + b.dy)).abs() <= eps; });
                  if (indexE >= 0) {
                      final itBox = c.chutes[c.nbTile].getBox(indexE);
                      newBox.y = itBox.y;
                      newBox.dy += itBox.dy;
                      c.chutes[c.nbTile].removeBox(indexE);
                  }

                  c.boxes.insert(1, newBox);
              }

              //On enlève la pièce traitée
              if(--inPieces[index].number <= 0){
                inPieces.removeAt(index);
              }
          }
          else{
            c.chutes[c.nbTile].addBox(c.boxes[0]);
          }
          c.boxes.removeAt(0);
      }

      // Transform last space to chutes
      for(Box box in c.boxes){
        c.chutes[c.nbTile].addBox(box);
      }
    
      return c;
    }

  static Future<Camion?> bestFit(FitParameters params){
    Camion? bestCamion = Imbric.fit(Camion(dx: params.c.dx, dy: params.c.dy), params.inPieces.map((p)=> p.clone()).toList(), params.currentScore != double.infinity);
    return Future<Camion?>.value((bestCamion == null || bestCamion.getScore() >= params.currentScore ? null : bestCamion));
  }

  static void sortPieces(List<Piece> inOutPieces){
      inOutPieces.sort((Piece a, Piece b) {return -a.getArea().compareTo(b.getArea()); });
    }

}