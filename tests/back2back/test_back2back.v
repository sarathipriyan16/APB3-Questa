// Test consecutive APB transfers without idle cycles.

task test_back2back;
  begin
    wr(8'h00, 32'h1111_1111);  // Write CTRL
    wr(8'h04, 32'h2222_2222);  // Write DATA
    wr(8'h08, 32'h3333_3333);  // Write SCRATCH

    rdr(8'h00);                // Read CTRL
    rdr(8'h04);                // Read DATA
    rdr(8'h08);                // Read SCRATCH
    rdr(8'h00);                // Read CTRL again
    rdr(8'h04);                // Read DATA again
  end
endtask
