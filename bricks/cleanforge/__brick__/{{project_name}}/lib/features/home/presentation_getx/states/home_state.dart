import 'package:get/get.dart';
import 'package:{{package_name}}/features/home/domain/entities/home_entity.dart';

class HomeState extends GetXState {
  final RxBool isLoading = false.obs;
  final homeData = Rxn<HomeEntity>();
}
