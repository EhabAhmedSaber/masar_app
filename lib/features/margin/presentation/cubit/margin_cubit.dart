import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/models/margin_model.dart';
import '../../domain/repositories/margin_repository.dart';

abstract class MarginState {
  const MarginState();
}

class MarginInitial extends MarginState {
  const MarginInitial();
}

class MarginLoading extends MarginState {
  const MarginLoading();
}

class MarginLoaded extends MarginState {
  final MarginDataModel marginData;
  const MarginLoaded(this.marginData);
}

class MarginError extends MarginState {
  final String message;
  const MarginError(this.message);
}

class MarginCubit extends Cubit<MarginState> {
  final MarginRepository repository;

  MarginCubit({required this.repository}) : super(const MarginInitial());

  Future<void> loadMargin() async {
    emit(const MarginLoading());
    try {
      final data = await repository.getMargin();
      emit(MarginLoaded(data));
    } catch (e) {
      emit(MarginError(e.toString()));
    }
  }
}
