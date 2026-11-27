import '../../data/models/margin_model.dart';

abstract class MarginRepository {
  Future<MarginDataModel> getMargin();
}
