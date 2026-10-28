// Test unaligned addresses and ensure DATA remains unchanged.

task test_unaligned;
  begin
    wr(8'h04, 32'h1234_5678);  // Set DATA
    wr(8'h05, 32'hAAAA_BBBB);  // Unaligned address
    wr(8'h06, 32'hCCCC_DDDD);  // Unaligned address
    wr(8'h07, 32'hEEEE_FFFF);  // Unaligned address
    rdr(8'h04);                // DATA must remain unchanged
  end
endtask
