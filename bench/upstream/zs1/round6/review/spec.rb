def foo = yield(1)
def t = foo(&:succ)
5.times { t }
