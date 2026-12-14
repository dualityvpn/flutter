import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'client_report_model.g.dart';

@JsonSerializable(createFactory: false)
class ClientReportModel extends Equatable {
  final String platform;
  final String description;
  final String configId;

  const ClientReportModel({
    required this.platform,
    required this.description,
    required this.configId,
  });

  factory ClientReportModel.create({
    required String configId,
    required String description,
  }) {
    return ClientReportModel(
      platform: Platform.operatingSystem,
      description: description,
      configId: configId,
    );
  }

  Map<String, dynamic> toJson() => _$ClientReportModelToJson(this);

  @override
  List<Object?> get props => [platform, description, configId];
}
