task test_ro_write;
  begin
    rdr(8'h0C);                  // Read ID before write
    wr(8'h0C, 32'h1234_5678);   // Attempt write to ID
    rdr(8'h0C);                  // ID must remain unchanged
  end
endtask
