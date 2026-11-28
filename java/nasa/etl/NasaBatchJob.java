package nasa.etl;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.HashSet;
import java.util.Set;
import java.util.TreeSet;

import org.apache.hadoop.conf.Configuration;
import org.apache.hadoop.conf.Configured;
import org.apache.hadoop.io.LongWritable;
import org.apache.hadoop.io.NullWritable;
import org.apache.hadoop.io.Text;
import org.apache.hadoop.mapreduce.Counter;
import org.apache.hadoop.mapreduce.Job;
import org.apache.hadoop.mapreduce.Mapper;
import org.apache.hadoop.mapreduce.Reducer;
import org.apache.hadoop.mapreduce.lib.input.FileInputFormat;
import org.apache.hadoop.mapreduce.lib.input.TextInputFormat;
import org.apache.hadoop.mapreduce.lib.output.FileOutputFormat;
import org.apache.hadoop.mapreduce.lib.output.MultipleOutputs;
import org.apache.hadoop.mapreduce.lib.output.TextOutputFormat;
import org.apache.hadoop.util.Tool;
import org.apache.hadoop.util.ToolRunner;

/**
 * One MapReduce job per batch. The mapper parses each line and emits tagged keys
 * (1 = Q1, 2 = Q2, 3 = Q3); a single reducer aggregates all three queries and writes
 * q1/q2/q3 through MultipleOutputs. Counters RECORDS and MALFORMED feed the stats file.
 */
public class NasaBatchJob extends Configured implements Tool {
    public static final String SEP = "\u0001";
    static final int TOP_N = 20;
    enum Count { RECORDS, MALFORMED }

    public static class ParseMapper extends Mapper<LongWritable, Text, Text, Text> {
        private final Text key = new Text();
        private final Text value = new Text();
        private final Text kept = new Text();
        private MultipleOutputs<NullWritable, Text> mos;

        @Override
        @SuppressWarnings({"unchecked", "rawtypes"})
        protected void setup(Context ctx) { mos = new MultipleOutputs(ctx); }   // "parsed" is NullWritable/Text

        @Override
        protected void cleanup(Context ctx) throws IOException, InterruptedException { mos.close(); }

        @Override
        protected void map(LongWritable offset, Text text, Context ctx) throws IOException, InterruptedException {
            ctx.getCounter(Count.RECORDS).increment(1);
            String line = new String(text.getBytes(), 0, text.getLength(), StandardCharsets.ISO_8859_1);
            LogLine r = LogLine.parse(line);
            if (r == null) {
                ctx.getCounter(Count.MALFORMED).increment(1);
                return;
            }
            // Keep the valid record (UTF-8 text, SEP-delimited) for the dataset-wide NasaFinalJob.
            kept.set(r.host + SEP + r.logDate + SEP + r.hour + SEP + r.path + SEP + r.status + SEP + r.bytes);
            mos.write("parsed", NullWritable.get(), kept, "parsed/part");
            key.set("1" + SEP + r.logDate + SEP + r.status);
            value.set(Long.toString(r.bytes));
            ctx.write(key, value);
            key.set("2" + SEP + r.path);
            value.set(r.host + SEP + r.bytes);
            ctx.write(key, value);
            key.set("3" + SEP + r.logDate + SEP + r.hour);
            value.set(r.host + SEP + (r.isError() ? "1" : "0"));
            ctx.write(key, value);
        }
    }

    /** Resource with its aggregates, ordered by request_count DESC then path ASC. */
    static final class Top implements Comparable<Top> {
        final String path; final long count, bytes; final int hosts;
        Top(String path, long count, long bytes, int hosts) { this.path = path; this.count = count; this.bytes = bytes; this.hosts = hosts; }
        public int compareTo(Top o) {
            if (count != o.count) return count > o.count ? -1 : 1;
            return path.compareTo(o.path);
        }
    }

    public static class AggregateReducer extends Reducer<Text, Text, NullWritable, Text> {
        private MultipleOutputs<NullWritable, Text> out;
        private final TreeSet<Top> top = new TreeSet<>();
        private final Text line = new Text();

        @Override
        protected void setup(Context ctx) { out = new MultipleOutputs<>(ctx); }

        @Override
        protected void reduce(Text key, Iterable<Text> values, Context ctx) throws IOException, InterruptedException {
            String[] k = key.toString().split(SEP, -1);
            switch (k[0]) {
                case "1": {
                    long count = 0, bytes = 0;
                    for (Text v : values) { count++; bytes += Long.parseLong(v.toString()); }
                    emit("q1", k[1] + SEP + k[2] + SEP + count + SEP + bytes);
                    break;
                }
                case "2": {
                    long count = 0, bytes = 0;
                    Set<String> hosts = new HashSet<>();
                    for (Text v : values) {
                        String[] p = v.toString().split(SEP, -1);
                        count++; bytes += Long.parseLong(p[1]); hosts.add(p[0]);
                    }
                    top.add(new Top(k[1], count, bytes, hosts.size()));
                    if (top.size() > TOP_N) top.pollLast();
                    break;
                }
                default: {
                    long total = 0, errors = 0;
                    Set<String> errHosts = new HashSet<>();
                    for (Text v : values) {
                        String[] p = v.toString().split(SEP, -1);
                        total++;
                        if (p[1].equals("1")) { errors++; errHosts.add(p[0]); }
                    }
                    double rate = (double) errors / (double) total;
                    emit("q3", k[1] + SEP + Integer.parseInt(k[2]) + SEP + errors + SEP + total + SEP + rate + SEP + errHosts.size());
                }
            }
        }

        @Override
        protected void cleanup(Context ctx) throws IOException, InterruptedException {
            for (Top t : top) emit("q2", t.path + SEP + t.count + SEP + t.bytes + SEP + t.hosts);
            out.close();
        }

        private void emit(String name, String row) throws IOException, InterruptedException {
            line.set(row);
            out.write(name, NullWritable.get(), line, name + "/part");
        }
    }

    @Override
    public int run(String[] args) throws Exception {
        if (args.length != 3) { System.err.println("usage: NasaBatchJob <input> <output> <parsed-dir>"); return 2; }
        Configuration conf = getConf();
        conf.set("textinputformat.record.delimiter", "\n");   // LF only; bare CR stays inside the line
        conf.setLong("mapreduce.input.fileinputformat.split.minsize", Long.MAX_VALUE);  // one split
        Job job = Job.getInstance(conf, "nasa-batch");
        job.setJarByClass(NasaBatchJob.class);
        job.setMapperClass(ParseMapper.class);
        job.setReducerClass(AggregateReducer.class);
        job.setNumReduceTasks(1);
        job.setMapOutputKeyClass(Text.class);
        job.setMapOutputValueClass(Text.class);
        job.setOutputKeyClass(NullWritable.class);
        job.setOutputValueClass(Text.class);
        job.setInputFormatClass(TextInputFormat.class);
        job.setOutputFormatClass(TextOutputFormat.class);
        for (String name : new String[] {"q1", "q2", "q3", "parsed"})
            MultipleOutputs.addNamedOutput(job, name, TextOutputFormat.class, NullWritable.class, Text.class);
        FileInputFormat.addInputPath(job, new org.apache.hadoop.fs.Path(args[0]));
        FileOutputFormat.setOutputPath(job, new org.apache.hadoop.fs.Path(args[1]));
        if (!job.waitForCompletion(false)) return 1;
        Counter records = job.getCounters().findCounter(Count.RECORDS);
        Counter malformed = job.getCounters().findCounter(Count.MALFORMED);
        // MultipleOutputs creates a query directory only when it writes a row (a batch with no
        // valid record has none), so create all of them to give every batch the same layout.
        for (String name : new String[] {"q1", "q2", "q3"}) Files.createDirectories(Paths.get(args[1], name));
        // Hand this batch's valid records to the dataset-wide job (survives the batch output cleanup).
        Path parsed = Paths.get(args[1], "parsed");
        Files.createDirectories(parsed);
        Files.createDirectories(Paths.get(args[2]).getParent());
        Files.move(parsed, Paths.get(args[2]));
        Path stats = Paths.get(args[1], "stats");
        Files.createDirectories(stats);
        Files.write(stats.resolve("part-r-00000"),
            (records.getValue() + SEP + malformed.getValue() + "\n").getBytes(StandardCharsets.UTF_8));
        return 0;
    }

    public static void main(String[] args) throws Exception {
        System.exit(ToolRunner.run(new Configuration(), new NasaBatchJob(), args));
    }
}
