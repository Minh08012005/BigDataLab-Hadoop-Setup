raw = LOAD '/tmp/pig_cast_test.txt'
USING PigStorage(',')
AS (id:chararray, coord:chararray);

typed = FOREACH raw GENERATE
    id,
    coord,
    (double)coord AS converted;

filtered = FILTER typed BY
    converted IS NOT NULL AND
    converted >= -90 AND
    converted <= 90;

DUMP filtered;
