# Source this file (do not execute it) from the project root, before EVERY command:  source scripts/env.sh
_nasa_java8="${NASA_JAVA8:-$HOME/bigdata-tools/jdk8u512-b09}"
if [ ! -x "$_nasa_java8/bin/javac" ]; then
    echo "env.sh: Java 8 JDK (with javac) not found at $_nasa_java8; set NASA_JAVA8" >&2; return 1 2>/dev/null || exit 1
fi
export HADOOP_HOME="${NASA_HADOOP_HOME:-$HOME/bigdata-tools/hadoop-3.3.6}"
# Rebuild PATH without jdk11/Hadoop entries from ~/.bashrc; Java 8 and Hadoop first.
_nasa_path=$(printf '%s' "$PATH" | tr ':' '\n' | grep -v -e '/jdk11/bin$' -e '/hadoop-3.3.6/bin$' -e '/hadoop-3.3.6/sbin$' | paste -sd: -)
export JAVA_HOME="$_nasa_java8"
export PATH="$JAVA_HOME/bin:$HADOOP_HOME/bin:$_nasa_path${NASA_EXTRA_PATH:+:$NASA_EXTRA_PATH}"   # NASA_EXTRA_PATH: optional dirs, e.g. a mongod install
# Project-owned local-mode Hadoop conf. REQUIRED: hadoop-env.sh in some Hadoop installs hard-codes JAVA_HOME=jdk11.
_nasa_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export HADOOP_CONF_DIR="$_nasa_root/work/hadoop-conf"
if [ ! -f "$HADOOP_CONF_DIR/core-site.xml" ]; then
    mkdir -p "$HADOOP_CONF_DIR" "$_nasa_root/work/hadoop-tmp"
    cat > "$HADOOP_CONF_DIR/core-site.xml" <<XML
<?xml version="1.0"?>
<configuration>
  <property><name>fs.defaultFS</name><value>file:///</value></property>
  <property><name>hadoop.tmp.dir</name><value>$_nasa_root/work/hadoop-tmp</value></property>
</configuration>
XML
    cat > "$HADOOP_CONF_DIR/mapred-site.xml" <<'XML'
<?xml version="1.0"?>
<configuration>
  <property><name>mapreduce.framework.name</name><value>local</value></property>
</configuration>
XML
    cp "$HADOOP_HOME/etc/hadoop/log4j.properties" "$HADOOP_CONF_DIR/" 2>/dev/null || true
fi
unset HIVE_HOME PIG_HOME HIVE_CONF_DIR   # manage.py configure writes these into .env
unset _nasa_java8 _nasa_path _nasa_root
echo "env.sh: $(java -version 2>&1 | head -1) | HADOOP_HOME=$HADOOP_HOME"
