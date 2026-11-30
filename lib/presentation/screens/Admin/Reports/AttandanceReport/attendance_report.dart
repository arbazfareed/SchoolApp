import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../../data/models/attendance_record.dart';
import '../../../../../data/repositories/attendance_repository.dart';

class AttendanceReportScreen extends StatefulWidget {
 const AttendanceReportScreen({super.key});
 @override State<AttendanceReportScreen> createState()=>_AttendanceReportScreenState();
}
class _AttendanceReportScreenState extends State<AttendanceReportScreen>{
 final _repo=AttendanceRepository();
 final _class=TextEditingController();
 final _section=TextEditingController();
 final _course=TextEditingController();
 DateTime _anchor=DateTime.now();
 String _period='Daily';
 bool _loading=false;
 List<AttendanceRecord> _records=[];
 String? _error;
 DateTime get _start {
  final d=DateTime(_anchor.year,_anchor.month,_anchor.day);
  if(_period=='Weekly')return d.subtract(Duration(days:d.weekday-1));
  if(_period=='Monthly')return DateTime(d.year,d.month);
  if(_period=='Yearly')return DateTime(d.year);
  return d;
 }
 DateTime get _end {
  if(_period=='Weekly')return _start.add(const Duration(days:6));
  if(_period=='Monthly')return DateTime(_start.year,_start.month+1,0);
  if(_period=='Yearly')return DateTime(_start.year,12,31);
  return _start;
 }
 Future<void> _load() async {
  if(_class.text.trim().isEmpty||_section.text.trim().isEmpty){setState(()=>_error='Enter class and section.');return;}
  setState(()=>_loading=true); _error=null;
  try {
   final rows=await _repo.classRange(className:_class.text.trim(),section:_section.text.trim(),start:_start,end:_end,courseId:_course.text.trim().isEmpty?null:_course.text.trim());
   if(mounted)setState(()=>_records=rows);
  } catch(e) {if(mounted)setState(()=>_error=e.toString());}
  finally {if(mounted)setState(()=>_loading=false);}
 }
 int _count(AttendanceStatus s)=>_records.where((r)=>r.status==s).length;
 String get _csv {
  final rows=<String>['Student ID,Course ID,Class,Section,Date,Status,Marked By,Note'];
  for(final r in _records){final vals=[r.studentId,r.courseId,r.className,r.section,r.dateKey,r.status.name,r.markedBy,r.note??''];rows.add(vals.map((v)=>'"'+v.replaceAll('"','""')+'"').join(','));}
  return rows.join('\n');
 }
 Future<void> _copyCsv() async {
  await Clipboard.setData(ClipboardData(text:_csv));
  if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('CSV copied. Paste into Excel or Sheets.')));
 }
 @override void dispose(){_class.dispose();_section.dispose();_course.dispose();super.dispose();}
 @override Widget build(BuildContext context){
  final total=_records.length;
  final attended=_count(AttendanceStatus.present)+_count(AttendanceStatus.late)+_count(AttendanceStatus.excused);
  final pct=total==0?0.0:100*attended/total;
  return Scaffold(appBar:AppBar(title:const Text('Attendance Reports'),actions:[IconButton(tooltip:'Copy CSV',icon:const Icon(Icons.download),onPressed:total==0?null:_copyCsv)]),body:ListView(padding:const EdgeInsets.all(16),children:[
   TextField(controller:_class,decoration:const InputDecoration(labelText:'Class name',border:OutlineInputBorder())),
   const SizedBox(height:10),
   TextField(controller:_section,decoration:const InputDecoration(labelText:'Section',border:OutlineInputBorder())),
   const SizedBox(height:10),
   TextField(controller:_course,decoration:const InputDecoration(labelText:'Course ID (optional)',border:OutlineInputBorder())),
   const SizedBox(height:12),
   Wrap(spacing:8,children:['Daily','Weekly','Monthly','Yearly'].map((p)=>ChoiceChip(label:Text(p),selected:_period==p,onSelected:(selected){if(selected)setState(()=>_period=p);})).toList()),
   const SizedBox(height:12),
   OutlinedButton.icon(onPressed:()=>showDatePicker(context:context,initialDate:_anchor,firstDate:DateTime(2000),lastDate:DateTime(2100)).then((d){if(d!=null&&mounted)setState(()=>_anchor=d);}),icon:const Icon(Icons.calendar_month),label:Text('Anchor: ${AttendanceRecord.dateKeyFor(_anchor)}')),
   const SizedBox(height:8),
   FilledButton.icon(onPressed:_loading?null:_load,icon:const Icon(Icons.search),label:const Text('Generate report')),
   if(_loading)const Padding(padding:EdgeInsets.all(16),child:Center(child:CircularProgressIndicator())),
   if(_error!=null)Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
   if(!_loading&&_records.isEmpty&&_error==null)const Padding(padding:EdgeInsets.only(top:12),child:Text('Generate a report to see attendance records.')),
   if(_records.isNotEmpty)Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text('Period: ${AttendanceRecord.dateKeyFor(_start)} — ${AttendanceRecord.dateKeyFor(_end)}'),
    Text('Records: $total'),
    Text('Attendance rate: ${pct.toStringAsFixed(1)}%'),
    Text('Present: ${_count(AttendanceStatus.present)}  Absent: ${_count(AttendanceStatus.absent)}'),
    Text('Late: ${_count(AttendanceStatus.late)}  Excused: ${_count(AttendanceStatus.excused)}')
   ])))),
   if(_records.isNotEmpty)ListTile(title:const Text('Export CSV'),subtitle:const Text('Copy for Excel or Google Sheets'),trailing:IconButton(icon:const Icon(Icons.copy),onPressed:_copyCsv)),
   ..._records.map((r)=>ListTile(title:Text(r.studentId),subtitle:Text('${r.dateKey} • ${r.courseId} • ${r.status.name}')))
  ]));
 }
}
