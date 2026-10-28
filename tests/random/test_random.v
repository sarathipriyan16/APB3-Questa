
task test_random;
  reg [7:0] a;
  reg [31:0] d;
  integer k;
  begin
    for (i = 0; i < n; i = i + 1) begin
      k = {$random(seed)} % 10;

      if (k < 7)
        a = ({$random(seed)} % 4) * 4;
      else if (k == 7)
        a = 8'h10 + ({$random(seed)} % 60) * 4;
      else if (k == 8)
        a = ({$random(seed)} % 16) | 8'h01;
      else
        a = 8'h0C;

      k = {$random(seed)} % 8;
      d = (k == 0) ? 32'h0000_0000 :
          (k == 1) ? 32'hFFFF_FFFF : $random(seed);

      if ({$random(seed)} % 2)
        wr(a, d);
      else
        rdr(a);

      bfm.idle({$random(seed)} % 3);
    end
  end
endtask

