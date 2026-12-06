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
    forever #5 clk = ~clk; // 10 time units period
  end

  // Testbench tasks
  task write_memory(input [addr_width-1:0] address, input [data_width-1:0] data);
    begin
      we = 1;
      a = address;
      di = data;
      @(posedge clk);
      we = 0; // Disable write after clock edge
      #1; // Allow time for memory to update
    end
  endtask

  task read_memory(input [addr_width-1:0] address, input [data_width-1:0] expected_data);
    begin
      dpra = address;
      #1; // Wait for output to stabilize
      if (dpo !== expected_data) begin
        $fatal(1, "[REQ_READ_OPERATION] FAIL: Expected %0h at address %0h, got %0h", expected_data, address, dpo);
      end
    end
  endtask

  // Test procedure
  initial begin
    // Initialize signals
    we = 0;
    a = 0;
    dpra = 0;
    di = 0;

    // Initialize memory with known values
    write_memory(4'h0, 8'hAA); // Write to first address
    write_memory(4'hF, 8'hBB); // Write to last address

    // [REQ_WRITE_OPERATION]
    write_memory(4'h1, 8'h00); // Write zero data
    write_memory(4'h2, 8'hCC); // Write non-zero data

    // [REQ_READ_OPERATION]
    read_memory(4'h0, 8'hAA); // Read first address
    read_memory(4'hF, 8'hBB); // Read last address
    read_memory(4'h1, 8'h00); // Read zero data
    read_memory(4'h2, 8'hCC); // Read non-zero data

    // [REQ_READ_WRITE_INDEPENDENCE]
    write_memory(4'h0, 8'hDD); // Write to first address
    read_memory(4'hF, 8'hBB); // Read last address while writing

    write_memory(4'hF, 8'hEE); // Write to last address
    read_memory(4'h0, 8'hDD); // Read first address while writing

    // [REQ_WRITE_DISABLED]
    we = 0; // Disable write
    write_memory(4'h1, 8'hFF); // Attempt to write
    read_memory(4'h1, 8'h00); // Ensure it remains unchanged

    // [REQ_READ_ADDRESS_CHANGE]
    dpra = 4'h0; // Change read address
    #1; // Wait for output to stabilize
    if (dpo !== 8'hAA) begin
      $fatal(1, "[REQ_READ_ADDRESS_CHANGE] FAIL: Expected %0h at address %0h, got %0h", 8'hAA, 4'h0, dpo);
    end

    dpra = 4'hF; // Change read address
    #1; // Wait for output to stabilize
    if (dpo !== 8'hBB) begin
      $fatal(1, "[REQ_READ_ADDRESS_CHANGE] FAIL: Expected %0h at address %0h, got %0h", 8'hBB, 4'hF, dpo);
    end

    // Final check
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
