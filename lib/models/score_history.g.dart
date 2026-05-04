// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'score_history.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ScoreHistoryAdapter extends TypeAdapter<ScoreHistory> {
  @override
  final int typeId = 0;

  @override
  ScoreHistory read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ScoreHistory(
      levelId: fields[0] as String,
      score: fields[1] as int,
      completedAt: fields[2] as DateTime,
      starsEarned: fields[3] as int,
      timeSpentSeconds: fields[4] as int,
    );
  }

  @override
  void write(BinaryWriter writer, ScoreHistory obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.levelId)
      ..writeByte(1)
      ..write(obj.score)
      ..writeByte(2)
      ..write(obj.completedAt)
      ..writeByte(3)
      ..write(obj.starsEarned)
      ..writeByte(4)
      ..write(obj.timeSpentSeconds);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScoreHistoryAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
