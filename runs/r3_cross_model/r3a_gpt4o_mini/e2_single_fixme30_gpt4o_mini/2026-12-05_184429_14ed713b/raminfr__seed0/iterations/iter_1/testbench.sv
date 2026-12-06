module tb_raminfr;

  // Parameters
  parameter addr_width = 4;
  parameter data_width = 8;
  parameter depth = 16;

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
    forever #5 clk = ~clk; // 10 time units period
  end

  // Testbench tasks
  task write_memory(input [addr_width-1:0] address, input [data_width-1:0] data);
    begin
      we = 1;
      a = address;
      di = data;
      @(posedge clk); // Wait for clock edge to write
      we = 0; // Disable write after clock edge
      #1; // Small delay to ensure data settles
    end
  endtask

  task read_memory(input [addr_width-1:0] address);
    begin
      dpra = address;
      #1; // Small delay to ensure read data is stable
    end
  endtask

  // Test procedure
  initial begin
    // Initialize signals
    we = 0;
    a = 0;
    dpra = 0;
    di = 0;

    // Initialize memory by writing known values
    write_memory(4'b0000, 8'h00); // Initialize address 0
    write_memory(4'b0001, 8'h00); // Initialize address 1
    write_memory(4'b0010, 8'h00); // Initialize address 2
    write_memory(4'b0011, 8'h00); // Initialize address 3
    write_memory(4'b1111, 8'h00); // Initialize address F

    // [REQ_WRITE_OPERATION] Write to first address
    write_memory(4'b0000, 8'hAA);
    read_memory(4'b0000);
    if (dpo !== 8'hAA) $fatal(1, "[REQ_WRITE_OPERATION] FAIL: Expected 0xAA at address 0x0, got %0h", dpo);

    // [REQ_WRITE_OPERATION] Write to last address
    write_memory(4'b1111, 8'hBB);
    read_memory(4'b1111);
    if (dpo !== 8'hBB) $fatal(1, "[REQ_WRITE_OPERATION] FAIL: Expected 0xBB at address 0xF, got %0h", dpo);

    // [REQ_WRITE_OPERATION] Write zero data
    write_memory(4'b0010, 8'h00);
    read_memory(4'b0010);
    if (dpo !== 8'h00) $fatal(1, "[REQ_WRITE_OPERATION] FAIL: Expected 0x00 at address 0x2, got %0h", dpo);

    // [REQ_WRITE_OPERATION] Write non-zero data
    write_memory(4'b0011, 8'hCC);
    read_memory(4'b0011);
    if (dpo !== 8'hCC) $fatal(1, "[REQ_WRITE_OPERATION] FAIL: Expected 0xCC at address 0x3, got %0h", dpo);

    // [REQ_READ_WRITE_INDEPENDENCE] Write to first address while reading last address
    write_memory(4'b0000, 8'hDD);
    read_memory(4'b1111);
    if (dpo !== 8'hBB) $fatal(1, "[REQ_READ_WRITE_INDEPENDENCE] FAIL: Expected 0xBB at address 0xF, got %0h", dpo);

    // [REQ_READ_WRITE_INDEPENDENCE] Write to last address while reading first address
    write_memory(4'b1111, 8'hEE);
    read_memory(4'b0000);
    if (dpo !== 8'hAA) $fatal(1, "[REQ_READ_WRITE_INDEPENDENCE] FAIL: Expected 0xAA at address 0x0, got %0h", dpo);

    // [REQ_WRITE_DISABLED] Write disabled, should not change memory
    we = 0;
    a = 4'b0001;
    di = 8'hFF;
    @(posedge clk); // Wait for clock edge
    read_memory(4'b0001);
    if (dpo !== 8'h00) $fatal(1, "[REQ_WRITE_DISABLED] FAIL: Expected 0x00 at address 0x1, got %0h", dpo);

    // [REQ_READ_ADDRESS_CHANGE] Change read address while clock is low
    read_memory(4'b0000);
    #1; // Ensure data is stable before checking
    if (dpo !== 8'hAA) $fatal(1, "[REQ_READ_ADDRESS_CHANGE] FAIL: Expected 0xAA at address 0x0, got %0h", dpo);
    
    // Change read address while clock is high
    @(posedge clk);
    read_memory(4'b1111);
    #1; // Ensure data is stable before checking
    if (dpo !== 8'hBB) $fatal(1, "[REQ_READ_ADDRESS_CHANGE] FAIL: Expected 0xBB at address 0xF, got %0h", dpo);

    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
