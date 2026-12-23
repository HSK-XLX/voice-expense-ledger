import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class Expense { const Expense({required this.id, required this.title, required this.amount, required this.category, required this.date, this.note}); final String id,title,category,date; final double amount; final String? note; }
class ExpenseStore {
  ExpenseStore._(); static final instance=ExpenseStore._(); Database? _db;
  Future<Database> get db async { if(_db!=null)return _db!; final dir=await getApplicationDocumentsDirectory(); _db=await openDatabase(p.join(dir.path,'money.sqlite'),version:1,onCreate:(db,_) async {await db.execute('CREATE TABLE expenses (id TEXT PRIMARY KEY,title TEXT NOT NULL,amount REAL NOT NULL,category TEXT NOT NULL,date TEXT NOT NULL,note TEXT)');}); return _db!; }
  Future<List<Expense>> month(String key) async { final rows=await (await db).query('expenses',where:'date LIKE ?',whereArgs:['$key%'],orderBy:'date DESC'); return rows.map((r)=>Expense(id:r['id'] as String,title:r['title'] as String,amount:(r['amount'] as num).toDouble(),category:r['category'] as String,date:r['date'] as String,note:r['note'] as String?)).toList(); }
  Future<void> add(Expense e) async => (await db).insert('expenses',{'id':e.id,'title':e.title,'amount':e.amount,'category':e.category,'date':e.date,'note':e.note});
}
