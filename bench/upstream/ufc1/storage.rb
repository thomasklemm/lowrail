# Active Storage differential: run from TREE/activestorage with -Ilib:test
require "test_helper"; require "database/setup"
Minitest.singleton_class.define_method(:autorun) {}; at_exit { exit!(0) }
$stdout.sync = true
FX = File.expand_path("test/fixtures/files")
def norm(s) = s.to_s.gsub(/0x\h+/, "0x").gsub(%r{/tmp/\S+}, "/tmp/X").gsub(/\b[a-z0-9]{28}\b/, "KEY").lines.first.to_s.strip[0, 170]
def jobs = ActiveJob::Base.queue_adapter.enqueued_jobs.map { _1["job_class"].sub("ActiveStorage::", "") }.tally.sort.map { |k, v| "#{k}x#{v}" }.join(",")
ActiveJob::Base.queue_adapter = :test
def t(name)
  ActiveJob::Base.queue_adapter.enqueued_jobs.clear
  r = begin; yield; rescue Exception => e; "#{e.class}: #{norm(e.message)}"; end
  puts "#{name}\t#{r.is_a?(String) ? norm(r) : r.inspect}\t[#{jobs}]"
end
def show(b, data)
  return "nil blob" unless b
  got = begin; b.download; rescue Exception => e; e.class; end
  "ct=#{b.content_type} size=#{b.byte_size} fn=#{b.filename} content=#{got == data.b ? "ok" : got.is_a?(String) ? "BAD(#{got.bytesize})" : got} opens=#{(b.open { |f| f.size } rescue $!.class)}"
end
D = "hello " * 50
JPG = File.binread("#{FX}/racecar.jpg")
def f(data, mode = "w+b") = File.open(File.join(Dir.mktmpdir, "a.txt"), mode).tap { _1.write(data) }
SRC = {
  "File path"        => -> { f(D).tap(&:close).then { File.open(_1.path, "rb") } },
  "File at end"      => -> { f(D).tap(&:flush) },
  "File unflushed"   => -> { f(D) },
  "File rewound"     => -> { f(D).tap(&:rewind) },
  "File unlinked"    => -> { f(D).tap { |x| x.rewind; File.unlink(x.path) } },
  "File renamed"     => -> { f(D).tap { |x| x.rewind; File.rename(x.path, x.path + "2") } },
  "Tempfile.create unlinked" => -> { Tempfile.create.tap { |x| x.write(D); x.rewind; File.unlink(x.path) } },
  "Tempfile anon"    => -> { Tempfile.create(anonymous: true).tap { |x| x.write(D); x.rewind } },
  "Tempfile"         => -> { Tempfile.new(["x", ".txt"]).tap { |x| x.write(D); x.rewind } },
  "Tempfile unlinked" => -> { Tempfile.new(["x", ".txt"]).tap { |x| x.write(D); x.rewind; x.unlink } },
  "StringIO"         => -> { StringIO.new(D) },
  "StringIO mid"     => -> { StringIO.new(D).tap { _1.read(6) } },
  "File mid"         => -> { f(D).tap { |x| x.rewind; x.read(6) } },
  "File text utf16"  => -> { f(D).tap(&:close).then { File.open(_1.path, "r:UTF-16LE:UTF-8") } },
  "closed File"      => -> { f(D).tap(&:close) },
  "closed Tempfile"  => -> { Tempfile.new.tap { |x| x.write(D); x.close } },
}
SRC.each do |n, mk|
  t("create_and_upload! #{n}") { show(ActiveStorage::Blob.create_and_upload!(io: mk.(), filename: "a.txt"), D) }
  t("attach hash #{n}") { u = User.create!(name: "x"); u.avatar.attach(io: mk.(), filename: "a.txt"); show(u.reload.avatar.blob, D) }
  t("attach direct #{n}") { u = User.create!(name: "x"); u.avatar.attach(mk.()); u.reload.avatar.blob.filename = "z"; show(u.reload.avatar.blob, D).sub(/fn=\S+/, "") }
end
img = -> { File.open("#{FX}/racecar.jpg") }
UP = -> { ActionDispatch::Http::UploadedFile.new(tempfile: Tempfile.new(["r", ".jpg"]).tap { |x| x.binmode; x.write(JPG); x.rewind }, filename: "racecar.jpg", type: "image/jpeg") }
[["file", -> { { io: img.(), filename: "racecar.jpg" } }], ["uploaded", UP], ["pathname", -> { Pathname("#{FX}/racecar.jpg") }],
 ["blob", -> { ActiveStorage::Blob.create_and_upload!(io: img.(), filename: "racecar.jpg") }], ["signed", -> { ActiveStorage::Blob.create_and_upload!(io: img.(), filename: "racecar.jpg").signed_id }]].each do |n, mk|
  t("img create #{n}") { u = User.create!(name: "a", avatar: mk.()); [show(u.avatar.blob, JPG), u.changed?, u.avatar.attached?] }
  t("img update #{n}") { u = User.create!(name: "a"); u.update!(name: "b", avatar: mk.()); [show(u.avatar.blob, JPG), u.changed?] }
  t("img many #{n}") { u = User.create!(name: "a", highlights: [mk.(), mk.()]); [u.highlights.count, u.highlights.map { show(_1.blob, JPG) }.uniq] }
  t("img replace #{n}") { u = User.create!(name: "a", avatar: mk.()); o = u.avatar.blob; u.avatar.attach(mk.()); [u.reload.avatar.blob.id != o.id, ActiveStorage::Attachment.where(record: u).count] }
  t("img in tx #{n}") { u = nil; r = User.transaction { u = User.create!(name: "a", avatar: mk.()); u.avatar.blob.service.exist?(u.avatar.key) }; [r, show(u.avatar.blob, JPG)] }
  t("img rollback #{n}") { u = nil; User.transaction { u = User.create!(name: "a", avatar: mk.()); raise ActiveRecord::Rollback }; [u.persisted?, ActiveStorage::Attachment.where(record_id: u.id || -1).count, u.save, show(u.avatar.blob, JPG)] }
  t("img invalid #{n}") { u = User.new(avatar: mk.()); k = Class.new(User) { def self.name = "User"; validates :name, presence: true }; v = k.new(avatar: mk.()); [v.save, v.name = "q", v.save, show(v.avatar.blob, JPG)] }
end
t("same blob twice") { b = ActiveStorage::Blob.create_and_upload!(io: img.(), filename: "racecar.jpg"); u = User.create!(name: "a"); u.highlights.attach(b, b); u.reload.highlights.count }
t("same io twice") { io = StringIO.new(D); u = User.create!(name: "a", avatar: { io:, filename: "a.txt" }, cover_photo: { io:, filename: "b.txt" }); [show(u.avatar.blob, D), show(u.cover_photo.blob, D)] }
t("frozen meta") { u = User.create!(name: "a", avatar: { io: StringIO.new(D), filename: "a.txt", metadata: { "k" => 1, custom: { a: 1 } } }); u.reload.avatar.metadata.except("analyzed", "identified").to_a }
t("identify false") { u = User.create!(name: "a", avatar: { io: img.(), filename: "x.bin", content_type: "application/x-foo", identify: false }); [u.avatar.content_type, u.avatar.metadata["identified"]] }
t("custom io") { io = Class.new { def initialize(s) = @s = StringIO.new(s); def read(*a) = @s.read(*a); def rewind = @s.rewind; def size = @s.size }.new(D); u = User.create!(name: "a", avatar: { io:, filename: "a.txt" }); show(u.avatar.blob, D) }
t("dup") { u = User.create!(name: "a", avatar: { io: img.(), filename: "racecar.jpg" }); d = u.dup; d.save!; [d.avatar.attached?, u.reload.avatar.attached?] }
t("blob filename ext") { b = ActiveStorage::Blob.create_and_upload!(io: StringIO.new(D), filename: "a.log", content_type: "text/plain"); b.open { File.extname(_1.path) } }
%w[a.csv a.md a.json a.docx a.jpg A.JPG a.svg].each { |fn| t("open ext #{fn}") { b = ActiveStorage::Blob.create_and_upload!(io: StringIO.new(D), filename: fn); b.open { [b.content_type, File.extname(_1.path)] } } }
%w[jpg jpeg JPG png tif heic webp gif].each { |x| t("variant fmt #{x}") { b = ActiveStorage::Blob.create_before_direct_upload!(filename: "a.#{x}", byte_size: 1, checksum: "x", content_type: Marcel::MimeType.for(extension: x.downcase)); v = b.variant(resize_to_limit: [100, 100]); [v.variation.transformations, v.variation.digest, v.filename.to_s, v.content_type] } }
t("compose") { a, b = %w[a b].map { |s| ActiveStorage::Blob.create_and_upload!(io: StringIO.new(s * 5), filename: "#{s}.txt") }; c = ActiveStorage::Blob.compose([a, b], filename: "c.txt"); [c.download, c.metadata.to_h, c.content_type] }
t("upload fails") { s = ActiveStorage::Blob.service; u = User.new(name: "a", avatar: { io: StringIO.new(D), filename: "a.txt" }); s.define_singleton_method(:upload) { |*, **| raise "boom" }; r = (u.save rescue $!.message); s.singleton_class.remove_method(:upload); [r, u.persisted?, User.exists?(u.id)] }
t("content_type=nil blob preds") { b = ActiveStorage::Blob.new; [b.image?, b.text?] }
t("purge attached") { u = User.create!(name: "a", avatar: { io: img.(), filename: "racecar.jpg" }); b = u.avatar.blob; u.avatar.purge; [u.avatar.attached?, ActiveStorage::Blob.exists?(b.id), b.service.exist?(b.key)] }
t("analyze after jobs") { u = User.create!(name: "a", avatar: { io: img.(), filename: "racecar.jpg" }); u.avatar.blob.analyze; u.reload.avatar.metadata.to_h.sort.to_a }
%w[video.mp4 audio.mp3 report.pdf icon.svg racecar.tif racecar.heic colors.bmp video.webm icon.psd racecar_rotated.jpg racecar_mirrored.jpg video_without_video_stream.mp4 rotated_video.mp4].each { |fn| t("analyze #{fn}") { b = ActiveStorage::Blob.create_and_upload!(io: File.open("#{FX}/#{fn}"), filename: fn); b.analyze; [b.content_type, b.metadata.to_h.sort.to_a] } }
t("signed_id tampered") { ActiveStorage::Blob.find_signed("x") }
["a/b.jpg", " a .jpg ", "a\0b.jpg", ".gitignore", "a:b.tar.gz", "\xFFx.png", "a.jpg\n"].each { |n| t("filename #{n.inspect}") { f = ActiveStorage::Filename.new(n); [f.base, f.extension, f.to_s] } }
