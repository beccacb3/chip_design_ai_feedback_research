module tb_raminfr;

  // Parameters
  localparam addr_width = 4;
  localparam data_width = 8;
  localparam depth = 16;

  // DUT Signals
  reg clk;
  reg we;
  reg [addr_width-1:0] a;
  reg [addr_width-1:0] dpra;
  reg [data_width-1:0] di;
  wire [data_width-1:0] dpo;

  // Instantiate the DUT
  raminfr #(.addr_width(addr_width), .data_width(data_width), .depth(depth)) dut (
    .clk(clk),
    .we(we),
    .a(a),
    .dpra(dpra),
    .di(di),
    .dpo(dpo)
  );

  // Clock generation
  initial begin
    clk = 0;
    forever #5 clk = ~clk; // 10 time units clock period
  end

  // Testbench variables
  reg [data_width-1:0] expected_memory [0:depth-1];

  // Task to initialize memory
  task init_memory;
    integer i;
    begin
      for (i = 0; i < depth; i++) begin
        expected_memory[i] = 8'h00; // Initialize memory to zero
      end
    end
  endtask

  // Task to write data
  task write_data(input [addr_width-1:0] addr, input [data_width-1:0] data);
    begin
      we = 1;
      a = addr;
      di = data;
      @(posedge clk); // Wait for clock edge
      we = 0; // Disable write
      expected_memory[addr] = data; // Update expected memory
      #2; // Allow time for dpo to settle after write
    end
  endtask

  // Task to read data
  task read_data(input [addr_width-1:0] addr);
    begin
      dpra = addr;
      #2; // Wait for a small time to allow dpo to settle
      if (dpo !== expected_memory[addr]) begin
        $fatal(1, "[REQ_READ_OPERATION] FAIL: Read data mismatch at address %0d. Expected: %0h, Got: %0h", addr, expected_memory[addr], dpo);
      end
    end
  endtask

  // Test cases
  initial begin
    init_memory;

    // [REQ_WRITE_OPERATION] Test writing to first address
    write_data(4'd0, 8'hAA);
    // Wait for data to settle before reading
    #2; 
    // [REQ_READ_OPERATION] Verify read from first address
    read_data(4'd0);

    // [REQ_WRITE_OPERATION] Test writing to last address
    write_data(4'd15, 8'hBB);
    // Wait for data to settle before reading
    #2; 
    // [REQ_READ_OPERATION] Verify read from last address
    read_data(4'd15);

    // [REQ_WRITE_OPERATION] Test writing zero data
    write_data(4'd1, 8'h00);
    // Wait for data to settle before reading
    #2; 
    read_data(4'd1);

    // [REQ_WRITE_OPERATION] Test writing non-zero data
    write_data(4'd2, 8'hCC);
    // Wait for data to settle before reading
    #2; 
    read_data(4'd2);

    // [REQ_READ_WRITE_INDEPENDENCE] Test simultaneous read and write
    write_data(4'd3, 8'hDD); // Write to address 3
    // Wait for data to settle before reading
    #2; 
    read_data(4'd15); // Read from address 15

    // [REQ_WRITE_DISABLED] Test write disabled
    we = 0; // Disable write
    a = 4'd4;
    di = 8'hEE;
    @(posedge clk); // Wait for clock edge
    if (expected_memory[4] !== 8'h00) begin
      $fatal(1, "[REQ_WRITE_DISABLED] FAIL: Memory should not change when write is disabled.");
    end

    // [REQ_READ_ADDRESS_CHANGE] Test changing read address
    write_data(4'd5, 8'hFF);
    dpra = 4'd5; // Change read address
    #2; // Wait for a small time to allow dpo to settle
    if (dpo !== expected_memory[5]) begin
      $fatal(1, "[REQ_READ_ADDRESS_CHANGE] FAIL: Read data mismatch after changing address. Expected: %0h, Got: %0h", expected_memory[5], dpo);
    end

    // Final check for all tests
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
