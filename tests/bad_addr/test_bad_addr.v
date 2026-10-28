// Test unmapped addresses and ensure CTRL remains unchanged.

task test_bad_addr;
  begin
    wr(8'h00, 32'h1234_5678);  // Set CTRL
    wr(8'h10, 32'hDEAD_BEEF);  // Invalid address
    wr(8'h40, 32'hAAAA_5555);  // Invalid address
    wr(8'hFC, 32'h8765_4321);  // Invalid address
    rdr(8'h00);                // CTRL must remain unchanged
  end
endtask
