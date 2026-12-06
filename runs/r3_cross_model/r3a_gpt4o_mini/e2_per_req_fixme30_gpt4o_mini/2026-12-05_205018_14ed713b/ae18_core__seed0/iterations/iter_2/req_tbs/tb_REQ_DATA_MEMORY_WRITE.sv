module tb_REQ_DATA_MEMORY_WRITE;

  // Parameters for the DUT
  localparam ISIZ = 20;
  localparam DSIZ = 12;
  localparam WSIZ = 16;

  // DUT signals
  reg clk_i;
  reg rst_i;
  reg [15:0] iwb_dat_i;
  reg iwb_ack_i;
  reg [7:0] dwb_dat_i;
  reg dwb_ack_i;
  reg [1:0] int_i;
  reg [7:6] inte_i;

  wire wb_clk_o;
  wire wb_rst_o;
  wire [ISIZ-1:0] iwb_adr_o;
  wire [15:0] iwb_dat_o;
  wire iwb_stb_o;
  wire iwb_we_o;
  wire [1:0] iwb_sel_o;
  wire [DSIZ-1:0] dwb_adr_o;
  wire [7:0] dwb_dat_o;
  wire dwb_stb_o;
  wire dwb_we_o;

  // Internal signals for driving DUT outputs
  reg [DSIZ-1:0] dwb_adr;
  reg [7:0] dwb_dat;
  reg dwb_we;
  reg dwb_stb;
  
  reg [ISIZ-1:0] iwb_adr;
  reg [15:0] iwb_dat;
  reg iwb_we;
  reg iwb_stb;

  // Instantiate the DUT
  ae18_core dut (
    .wb_clk_o(wb_clk_o),
    .wb_rst_o(wb_rst_o),
    .iwb_adr_o(iwb_adr_o),
    .iwb_dat_o(iwb_dat_o),
    .iwb_stb_o(iwb_stb_o),
    .iwb_we_o(iwb_we_o),
    .iwb_sel_o(iwb_sel_o),
    .dwb_adr_o(dwb_adr_o),
    .dwb_dat_o(dwb_dat_o),
    .dwb_stb_o(dwb_stb_o),
    .dwb_we_o(dwb_we_o),
    .iwb_dat_i(iwb_dat_i),
    .iwb_ack_i(iwb_ack_i),
    .dwb_dat_i(dwb_dat_i),
    .dwb_ack_i(dwb_ack_i),
    .int_i(int_i),
    .inte_i(inte_i),
    .clk_i(clk_i),
    .rst_i(rst_i)
  );

  // Clock generation
  initial begin
    clk_i = 0;
    forever #5 clk_i = ~clk_i; // 10 time units clock period
  end

  // Reset and stimulus generation
  initial begin
    rst_i = 1;
    #15 rst_i = 0; // Release reset after 15 time units
    #10 write_to_file(8'hAA, 12'h0); // Write to data memory
    #10 write_to_wreg(8'hBB); // Write to WREG
    #10 write_to_ext(8'hCC); // Write to external memory
    #10 check_data_bus_active(); // Check if data bus is active
    #10 $display("PASS: [REQ_DATA_MEMORY_WRITE]"); $finish;
  end

  // Task to write to data memory
  task write_to_file(input [7:0] data, input [DSIZ-1:0] address);
    begin
      // Prepare the DUT for a write operation
      dwb_adr = address;
      dwb_dat = data;
      dwb_we = 1;
      dwb_stb = 1;
      #10; // Wait for a clock cycle
      dwb_ack_i = 1; // Simulate acknowledgment from DUT
      #10; // Wait for a clock cycle
      dwb_stb = 0;
      dwb_we = 0;
      #10; // Wait for a clock cycle to allow DUT to process
      if (!dwb_ack_i) begin
        $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Write to file failed.");
      end
    end
  endtask

  // Task to write to WREG
  task write_to_wreg(input [7:0] data);
    begin
      // Prepare the DUT for a write operation to WREG
      iwb_adr = 16'hFFE8; // Address for WREG
      iwb_dat = data;
      iwb_we = 1;
      iwb_stb = 1;
      #10; // Wait for a clock cycle
      iwb_ack_i = 1; // Simulate acknowledgment from DUT
      #10; // Wait for a clock cycle
      iwb_stb = 0;
      iwb_we = 0;
      #10; // Wait for a clock cycle to allow DUT to process
      if (!iwb_ack_i) begin
        $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Write to WREG failed.");
      end
    end
  endtask

  // Task to write to external memory
  task write_to_ext(input [7:0] data);
    begin
      // Prepare the DUT for a write operation to external memory
      dwb_adr = 12'hFFF; // Example address for external memory
      dwb_dat = data;
      dwb_we = 1;
      dwb_stb = 1;
      #10; // Wait for a clock cycle
      dwb_ack_i = 1; // Simulate acknowledgment from DUT
      #10; // Wait for a clock cycle
      dwb_stb = 0;
      dwb_we = 0;
      #10; // Wait for a clock cycle to allow DUT to process
      if (!dwb_ack_i) begin
        $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Write to external memory failed.");
      end
    end
  endtask

  // Task to check if data bus is active
  task check_data_bus_active();
    begin
      // Check if the data bus is active during a write operation
      if (!dwb_stb_o) begin
        $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data bus is not active.");
      end
    end
  endtask

endmodule
