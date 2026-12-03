module tb_raminfr;
  parameter addr_width = 4;
  parameter data_width = 8;
  parameter depth = 16;

  logic clk;
  logic we;
  logic [addr_width-1:0] a;
  logic [addr_width-1:0] dpra;
  logic [data_width-1:0] di;
  logic [data_width-1:0] dpo;

  // DUT instantiation
  raminfr #(
    .addr_width(addr_width),
    .data_width(data_width),
    .depth(depth)
  ) dut (
    .clk(clk),
    .we(we),
    .a(a),
    .dpra(dpra),
    .di(di),
    .dpo(dpo)
  );

  // Clock generation
  initial clk = 0;
  always #5 clk = ~clk;

  // Testbench local memory model for expected values
  logic [data_width-1:0] mem_model [depth];

  // Task to initialize memory model and DUT memory
  task init_memory();
    // Initialize model
    for (int i = 0; i < depth; i++) begin
      mem_model[i] = '0;
    end
    // Initialize DUT memory by writing zeros to all addresses
    for (int i = 0; i < depth; i++) begin
      @(posedge clk);
      we = 1;
      a = i[addr_width-1:0];
      di = '0;
      @(posedge clk);
      we = 0;
    end
  endtask

  // Task to perform write operation
  task write_mem(input [addr_width-1:0] addr, input [data_width-1:0] data);
    @(posedge clk);
    we = 1;
    a = addr;
    di = data;
    @(posedge clk);
    we = 0;
    mem_model[addr] = data;
  endtask

  // Task to check read operation
  task check_read(input [addr_width-1:0] addr, input [data_width-1:0] expected, input string req_id);
    dpra = addr;
    #1; // Small delay for combinational read
    if (dpo !== expected) begin
      $fatal(1, "FAIL [%s]: Read at address %0d expected %0d, got %0d", req_id, addr, expected, dpo);
    end
  endtask

  // Task to check write disabled behavior
  task check_write_disabled(input [addr_width-1:0] addr, input [data_width-1:0] data, input string req_id);
    // First write known data
    write_mem(addr, data);
    // Now try to write different data with we=0
    @(posedge clk);
    we = 0;
    a = addr;
    di = ~data;
    @(posedge clk);
    // Check that memory content unchanged
    check_read(addr, data, req_id);
  endtask

  // Main test sequence
  initial begin
    // Initialize signals
    we = 0;
    a = '0;
    dpra = '0;
    di = '0;

    // Initialize memory model and DUT
    init_memory();

    // Test 1: Write first address [REQ_WRITE_OPERATION]
    write_mem(0, 8'hA5);
    check_read(0, 8'hA5, "REQ_WRITE_OPERATION");

    // Test 2: Write last address [REQ_WRITE_OPERATION]
    write_mem(depth-1, 8'h5A);
    check_read(depth-1, 8'h5A, "REQ_WRITE_OPERATION");

    // Test 3: Write zero data [REQ_WRITE_OPERATION]
    write_mem(1, 8'h00);
    check_read(1, 8'h00, "REQ_WRITE_OPERATION");

    // Test 4: Write non-zero data [REQ_WRITE_OPERATION]
    write_mem(2, 8'hFF);
    check_read(2, 8'hFF, "REQ_WRITE_OPERATION");

    // Test 5: Read first address [REQ_READ_OPERATION]
    check_read(0, 8'hA5, "REQ_READ_OPERATION");

    // Test 6: Read last address [REQ_READ_OPERATION]
    check_read(depth-1, 8'h5A, "REQ_READ_OPERATION");

    // Test 7: Read zero data [REQ_READ_OPERATION]
    check_read(1, 8'h00, "REQ_READ_OPERATION");

    // Test 8: Read non-zero data [REQ_READ_OPERATION]
    check_read(2, 8'hFF, "REQ_READ_OPERATION");

    // Test 9: Write first, read last simultaneously [REQ_READ_WRITE_INDEPENDENCE]
    @(posedge clk);
    we = 1;
    a = 0;
    di = 8'h11;
    dpra = depth-1;
    #1;
    if (dpo !== 8'h5A) begin
      $fatal(1, "FAIL [REQ_READ_WRITE_INDEPENDENCE]: Read during write expected %0d, got %0d", 8'h5A, dpo);
    end
    @(posedge clk);
    we = 0;
    mem_model[0] = 8'h11;
    check_read(0, 8'h11, "REQ_READ_WRITE_INDEPENDENCE");

    // Test 10: Write last, read first simultaneously [REQ_READ_WRITE_INDEPENDENCE]
    @(posedge clk);
    we = 1;
    a = depth-1;
    di = 8'h22;
    dpra = 0;
    #1;
    if (dpo !== 8'h11) begin
      $fatal(1, "FAIL [REQ_READ_WRITE_INDEPENDENCE]: Read during write expected %0d, got %0d", 8'h11, dpo);
    end
    @(posedge clk);
    we = 0;
    mem_model[depth-1] = 8'h22;
    check_read(depth-1, 8'h22, "REQ_READ_WRITE_INDEPENDENCE");

    // Test 11: Write disabled with zero data [REQ_WRITE_DISABLED]
    check_write_disabled(3, 8'h33, "REQ_WRITE_DISABLED");

    // Test 12: Write disabled with non-zero data [REQ_WRITE_DISABLED]
    check_write_disabled(4, 8'h44, "REQ_WRITE_DISABLED");

    // Test 13: Read address change - first address, clock low [REQ_READ_ADDRESS_CHANGE]
    write_mem(5, 8'h55);
    wait (clk == 0);
    dpra = 5;
    #1;
    if (dpo !== 8'h55) begin
      $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE]: Read at address 5 expected %0d, got %0d", 8'h55, dpo);
    end

    // Test 14: Read address change - last address, clock low [REQ_READ_ADDRESS_CHANGE]
    write_mem(depth-1, 8'h66);
    wait (clk == 0);
    dpra = depth-1;
    #1;
    if (dpo !== 8'h66) begin
      $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE]: Read at address %0d expected %0d, got %0d", depth-1, 8'h66, dpo);
    end

    // Test 15: Read address change - first address, clock high [REQ_READ_ADDRESS_CHANGE]
    write_mem(6, 8'h77);
    wait (clk == 1);
    dpra = 6;
    #1;
    if (dpo !== 8'h77) begin
      $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE]: Read at address 6 expected %0d, got %0d", 8'h77, dpo);
    end

    // Test 16: Read address change - last address, clock high [REQ_READ_ADDRESS_CHANGE]
    write_mem(depth-1, 8'h88);
    wait (clk == 1);
    dpra = depth-1;
    #1;
    if (dpo !== 8'h88) begin
      $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE]: Read at address %0d expected %0d, got %0d", depth-1, 8'h88, dpo);
    end

    // Test 17: Write to all addresses and verify [REQ_WRITE_OPERATION]
    for (int i = 0; i < depth; i++) begin
      write_mem(i, i[data_width-1:0]);
    end
    for (int i = 0; i < depth; i++) begin
      check_read(i, i[data_width-1:0], "REQ_WRITE_OPERATION");
    end

    // Test 18: Read all addresses after writes [REQ_READ_OPERATION]
    for (int i = 0; i < depth; i++) begin
      check_read(i, i[data_width-1:0], "REQ_READ_OPERATION");
    end

    // Test 19: Write disabled - verify no change for all addresses [REQ_WRITE_DISABLED]
    for (int i = 0; i < depth; i++) begin
      check_write_disabled(i, i[data_width-1:0], "REQ_WRITE_DISABLED");
    end

    // Test 20: Simultaneous read/write at different addresses [REQ_READ_WRITE_INDEPENDENCE]
    for (int i = 0; i < depth; i++) begin
      int write_addr = i;
      int read_addr = (i + 1) % depth;
      logic [data_width-1:0] expected_read;
      logic [data_width-1:0] new_data;
      
      expected_read = mem_model[read_addr];
      new_data = ~mem_model[write_addr];
      
      @(posedge clk);
      we = 1;
      a = write_addr[addr_width-1:0];
      di = new_data;
      dpra = read_addr[addr_width-1:0];
      #1;
      if (dpo !== expected_read) begin
        $fatal(1, "FAIL [REQ_READ_WRITE_INDEPENDENCE]: Simultaneous read/write expected %0d, got %0d", expected_read, dpo);
      end
      @(posedge clk);
      we = 0;
      mem_model[write_addr] = new_data;
    end

    // Test 21: Read address change with clock toggling [REQ_READ_ADDRESS_CHANGE]
    for (int i = 0; i < depth; i++) begin
      dpra = i[addr_width-1:0];
      #1;
      if (dpo !== mem_model[i]) begin
        $fatal(1, "FAIL [REQ_READ_ADDRESS_CHANGE]: Read at address %0d expected %0d, got %0d", i, mem_model[i], dpo);
      end
      #5; // Wait for clock edge
    end

    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
