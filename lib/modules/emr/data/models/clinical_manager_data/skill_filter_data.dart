class EmployeeTypeSkillData {
  final int employeeTypeId;
  final String employeeType;
  final String? color;
  final String abbreviation;
  final int departmentId;
  final List<int> childEmpTypeId;
  final int? masterEmpTypeId;
  final int? roleId;
  final int? templateIdParttime;
  final int? templateIdPerdiem;
  final int? templateIdSalaried;
  final String? roleName;
  final String? masterEmpTypeName;
  final List<String?> childEmpTypeNames;

  EmployeeTypeSkillData({
    required this.employeeTypeId,
    required this.employeeType,
    this.color,
    required this.abbreviation,
    required this.departmentId,
    required this.childEmpTypeId,
    this.masterEmpTypeId,
    this.roleId,
    this.templateIdParttime,
    this.templateIdPerdiem,
    this.templateIdSalaried,
    this.roleName,
    this.masterEmpTypeName,
    required this.childEmpTypeNames,
  });
}