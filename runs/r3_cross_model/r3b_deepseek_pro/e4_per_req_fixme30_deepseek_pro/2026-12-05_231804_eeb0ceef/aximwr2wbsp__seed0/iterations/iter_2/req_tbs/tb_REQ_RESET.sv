module tb_REQ_RESET;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Clock and reset
    reg clk;
    reg reset_n;

    // AXI write address channel
    wire                        o_axi_awready;
    reg  [C_AXI_ID_WIDTH-1:0]   i_axi_awid;
    reg  [C_AXI_ADDR_WIDTH-1:0] i_axi_awaddr;
    reg  [7:0]                  i_axi_awlen;
    reg  [2:0]                  i_axi_awsize;
    reg  [1:0]                  i_axi_awburst;
    reg  [0:0]                  i_axi_awlock;
    reg  [3:0]                  i_axi_awcache;
    reg  [2:0]                  i_axi_awprot;
    reg  [3:0]                  i_axi_awqos;
    reg                         i_axi_awvalid;

    // AXI write data channel
    wire                        o_axi_wready;
    reg  [C_AXI_DATA_WIDTH-1:0] i_axi_wdata;
    reg  [C_AXI_DATA_WIDTH/8-1:0] i_axi_wstrb;
    reg                         i_axi_wlast;
    reg                         i_axi_wvalid;

    // AXI write response channel
    wire [C_AXI_ID_WIDTH-1:0]   o_axi_bid;
    wire [1:0]                  o_axi_bresp;
    wire                        o_axi_bvalid;
    reg                         i_axi_bready;

    // Wishbone interface
    wire                        o_wb_cyc;
    wire                        o_wb_stb;
    wire [(AW-1):0]             o_wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] o_wb_data;
    wire [C_AXI_DATA_WIDTH/8-1:0] o_wb_sel;
    reg                         i_wb_ack;
    reg                         i_wb_stall;
    reg                         i_wb_err;

    // DUT instantiation
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH  (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW              (AW),
        .LGFIFO          (LGFIFO)
    ) dut (
        .i_axi_clk      (clk),
        .i_axi_reset_n  (reset_n),
        .o_axi_awready  (o_axi_awready),
        .i_axi_awid     (i_axi_awid),
        .i_axi_awaddr   (i_axi_awaddr),
        .i_axi_awlen    (i_axi_awlen),
        .i_axi_awsize   (i_axi_awsize),
        .i_axi_awburst  (i_axi_awburst),
        .i_axi_awlock   (i_axi_awlock),
        .i_axi_awcache  (i_axi_awcache),
        .i_axi_awprot   (i_axi_awprot),
        .i_axi_awqos    (i_axi_awqos),
        .i_axi_awvalid  (i_axi_awvalid),
        .o_axi_wready   (o_axi_wready),
        .i_axi_wdata    (i_axi_wdata),
        .i_axi_wstrb    (i_axi_wstrb),
        .i_axi_wlast    (i_axi_wlast),
        .i_axi_wvalid   (i_axi_wvalid),
        .o_axi_bid      (o_axi_bid),
        .o_axi_bresp    (o_axi_bresp),
        .o_axi_bvalid   (o_axi_bvalid),
        .i_axi_bready   (i_axi_bready),
        .o_wb_cyc       (o_wb_cyc),
        .o_wb_stb       (o_wb_stb),
        .o_wb_addr      (o_wb_addr),
        .o_wb_data      (o_wb_data),
        .o_wb_sel       (o_wb_sel),
        .i_wb_ack       (i_wb_ack),
        .i_wb_stall     (i_wb_stall),
        .i_wb_err       (i_wb_err)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task to initialize all inputs to inactive state
    task automatic init_inputs;
    begin
        i_axi_awid    = '0;
        i_axi_awaddr  = '0;
        i_axi_awlen   = '0;
        i_axi_awsize  = '0;
        i_axi_awburst = '0;
        i_axi_awlock  = '0;
        i_axi_awcache = '0;
        i_axi_awprot  = '0;
        i_axi_awqos   = '0;
        i_axi_awvalid = 1'b0;
        i_axi_wdata   = '0;
        i_axi_wstrb   = '0;
        i_axi_wlast   = 1'b0;
        i_axi_wvalid  = 1'b0;
        i_axi_bready  = 1'b0;
        i_wb_ack      = 1'b0;
        i_wb_stall    = 1'b0;
        i_wb_err      = 1'b0;
    end
    endtask

    // Task to drive a complete AXI write transaction (address + single data beat)
    task automatic drive_axi_write;
        input [C_AXI_ID_WIDTH-1:0]   awid;
        input [C_AXI_ADDR_WIDTH-1:0] awaddr;
        input [7:0]                  awlen;
        input [C_AXI_DATA_WIDTH-1:0] wdata;
        input [C_AXI_DATA_WIDTH/8-1:0] wstrb;
    begin
        // Drive address
        i_axi_awid    = awid;
        i_axi_awaddr  = awaddr;
        i_axi_awlen   = awlen;
        i_axi_awsize  = 3'b010;  // 4 bytes
        i_axi_awburst = 2'b01;   // INCR
        i_axi_awlock  = 1'b0;
        i_axi_awcache = 4'b0000;
        i_axi_awprot  = 3'b000;
        i_axi_awqos   = 4'b0000;
        i_axi_awvalid = 1'b1;

        // Wait for address handshake
        @(posedge clk);
        while (!o_axi_awready) begin
            @(posedge clk);
        end
        i_axi_awvalid = 1'b0;

        // Drive data
        i_axi_wdata  = wdata;
        i_axi_wstrb  = wstrb;
        i_axi_wlast  = 1'b1;
        i_axi_wvalid = 1'b1;

        // Wait for data handshake
        @(posedge clk);
        while (!o_axi_wready) begin
            @(posedge clk);
        end
        i_axi_wvalid = 1'b0;
        i_axi_wlast  = 1'b0;
    end
    endtask

    // Task to check reset values of all output control signals
    // Per spec: FIFO pointers, length counters, filling flag,
    // Wishbone cycle/strobe, error state, and error FIFO must be cleared.
    // We check observable control outputs: o_axi_awready, o_axi_wready,
    // o_axi_bvalid, o_wb_cyc, o_wb_stb.
    // o_axi_bid and o_axi_bresp are data-path response signals and
    // are not required to be zero when bvalid is deasserted.
    task automatic check_reset_values;
    begin
        // Check AXI handshake ready signals (control)
        if (o_axi_awready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] o_axi_awready not 0 after reset (got %b)", o_axi_awready);
        end
        if (o_axi_wready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] o_axi_wready not 0 after reset (got %b)", o_axi_wready);
        end

        // Check AXI response valid (control)
        if (o_axi_bvalid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] o_axi_bvalid not 0 after reset (got %b)", o_axi_bvalid);
        end

        // Check Wishbone control signals
        if (o_wb_cyc !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] o_wb_cyc not 0 after reset (got %b)", o_wb_cyc);
        end
        if (o_wb_stb !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] o_wb_stb not 0 after reset (got %b)", o_wb_stb);
        end
    end
    endtask

    // Task to apply reset and check values
    task automatic apply_reset_and_check;
    begin
        // Assert reset
        reset_n = 1'b0;
        @(posedge clk);
        @(posedge clk);
        @(posedge clk);  // Hold reset for multiple cycles

        // Check reset values while reset is asserted
        check_reset_values();

        // Release reset
        reset_n = 1'b1;
        @(posedge clk);
        @(posedge clk);  // Allow time for reset release to propagate

        // Check that outputs remain at reset values after release
        check_reset_values();
    end
    endtask

    // Task to verify internal state is cleared by checking functional behavior
    task automatic verify_internal_state_cleared;
    begin
        // After reset, DUT should accept a new transaction cleanly
        // Drive a simple AXI write
        drive_axi_write(6'h10, 28'h0010000, 8'h00, 32'hA5A5A5A5, 4'hF);

        // Wait for Wishbone transaction to start
        @(posedge clk);
        while (!o_wb_cyc) begin
            @(posedge clk);
        end

        // Complete Wishbone transaction
        i_wb_ack = 1'b1;
        @(posedge clk);
        i_wb_ack = 1'b0;

        // Check AXI response
        i_axi_bready = 1'b1;
        @(posedge clk);
        while (!o_axi_bvalid) begin
            @(posedge clk);
        end
        if (o_axi_bresp !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_RESET] Transaction after reset failed with bresp=%b", o_axi_bresp);
        end
        if (o_axi_bid !== 6'h10) begin
            $fatal(1, "FAIL: [REQ_RESET] Transaction after reset returned wrong bid=%h", o_axi_bid);
        end
        i_axi_bready = 1'b0;
    end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        reset_n = 1'b1;
        init_inputs();

        // ============================================
        // Test 1: Reset asserted from idle state
        // ============================================
        $display("Test 1: Reset asserted from idle state");
        apply_reset_and_check();

        // ============================================
        // Test 2: Reset asserted during active AXI transaction
        // ============================================
        $display("Test 2: Reset asserted during active AXI transaction");

        // Start an AXI write transaction (address phase)
        i_axi_awid    = 6'h01;
        i_axi_awaddr  = 28'h0001000;
        i_axi_awlen   = 8'h00;
        i_axi_awsize  = 3'b010;
        i_axi_awburst = 2'b01;
        i_axi_awlock  = 1'b0;
        i_axi_awcache = 4'b0000;
        i_axi_awprot  = 3'b000;
        i_axi_awqos   = 4'b0000;
        i_axi_awvalid = 1'b1;

        @(posedge clk);
        // Assert reset while address is being driven
        reset_n = 1'b0;
        i_axi_awvalid = 1'b0;
        @(posedge clk);
        @(posedge clk);
        @(posedge clk);

        // Check reset values
        check_reset_values();

        // Release reset
        reset_n = 1'b1;
        @(posedge clk);
        @(posedge clk);
        check_reset_values();

        // ============================================
        // Test 3: Reset asserted during Wishbone transaction
        // ============================================
        $display("Test 3: Reset asserted during Wishbone transaction");

        // First, complete a full AXI write to start a Wishbone transaction
        drive_axi_write(6'h02, 28'h0002000, 8'h00, 32'hDEADBEEF, 4'hF);

        // Allow Wishbone transaction to start
        @(posedge clk);
        @(posedge clk);

        // Assert reset while Wishbone transaction is in progress
        reset_n = 1'b0;
        @(posedge clk);
        @(posedge clk);
        @(posedge clk);

        // Check reset values
        check_reset_values();

        // Release reset
        reset_n = 1'b1;
        @(posedge clk);
        @(posedge clk);
        check_reset_values();

        // ============================================
        // Test 4: Reset asserted with data in FIFOs
        // ============================================
        $display("Test 4: Reset asserted with data in FIFOs");

        // Drive multiple AXI writes to fill FIFOs
        drive_axi_write(6'h03, 28'h0003000, 8'h00, 32'hAAAAAAAA, 4'hF);
        drive_axi_write(6'h04, 28'h0004000, 8'h00, 32'hBBBBBBBB, 4'hF);
        drive_axi_write(6'h05, 28'h0005000, 8'h00, 32'hCCCCCCCC, 4'hF);

        // Assert reset
        reset_n = 1'b0;
        @(posedge clk);
        @(posedge clk);
        @(posedge clk);

        // Check reset values
        check_reset_values();

        // Release reset
        reset_n = 1'b1;
        @(posedge clk);
        @(posedge clk);
        check_reset_values();

        // Verify internal state cleared by running a transaction
        verify_internal_state_cleared();

        // ============================================
        // Test 5: Reset asserted during error condition
        // ============================================
        $display("Test 5: Reset asserted during error condition");

        // Start a Wishbone transaction and inject error
        drive_axi_write(6'h06, 28'h0006000, 8'h00, 32'hDEADBEEF, 4'hF);

        // Wait for Wishbone cycle to start
        @(posedge clk);
        while (!o_wb_cyc) begin
            @(posedge clk);
        end

        // Inject error
        i_wb_err = 1'b1;
        i_wb_ack = 1'b1;
        @(posedge clk);
        i_wb_err = 1'b0;
        i_wb_ack = 1'b0;

        // Assert reset
        reset_n = 1'b0;
        @(posedge clk);
        @(posedge clk);
        @(posedge clk);

        // Check reset values
        check_reset_values();

        // Release reset
        reset_n = 1'b1;
        @(posedge clk);
        @(posedge clk);
        check_reset_values();

        // ============================================
        // Test 6: Reset precedence over concurrent operations
        // ============================================
        $display("Test 6: Reset precedence over concurrent operations");

        // Drive AXI address and data simultaneously with reset
        i_axi_awid    = 6'h07;
        i_axi_awaddr  = 28'h0007000;
        i_axi_awlen   = 8'h00;
        i_axi_awsize  = 3'b010;
        i_axi_awburst = 2'b01;
        i_axi_awlock  = 1'b0;
        i_axi_awcache = 4'b0000;
        i_axi_awprot  = 3'b000;
        i_axi_awqos   = 4'b0000;
        i_axi_awvalid = 1'b1;
        i_axi_wdata   = 32'hFFFFFFFF;
        i_axi_wstrb   = 4'hF;
        i_axi_wlast   = 1'b1;
        i_axi_wvalid  = 1'b1;

        // Assert reset in the same cycle
        reset_n = 1'b0;
        @(posedge clk);
        i_axi_awvalid = 1'b0;
        i_axi_wvalid  = 1'b0;
        i_axi_wlast   = 1'b0;
        @(posedge clk);
        @(posedge clk);
        @(posedge clk);

        // Check reset values - reset should take precedence
        check_reset_values();

        // Release reset
        reset_n = 1'b1;
        @(posedge clk);
        @(posedge clk);
        check_reset_values();

        // ============================================
        // Test 7: Multiple reset assertions
        // ============================================
        $display("Test 7: Multiple reset assertions");

        // Assert reset multiple times
        repeat (3) begin
            reset_n = 1'b0;
            @(posedge clk);
            @(posedge clk);
            check_reset_values();
            reset_n = 1'b1;
            @(posedge clk);
            @(posedge clk);
            check_reset_values();
        end

        // ============================================
        // Test 8: Reset release and immediate operation
        // ============================================
        $display("Test 8: Reset release and immediate operation");

        // Assert reset
        reset_n = 1'b0;
        @(posedge clk);
        @(posedge clk);
        check_reset_values();

        // Release reset
        reset_n = 1'b1;
        @(posedge clk);
        check_reset_values();

        // Immediately start a new transaction after reset release
        drive_axi_write(6'h08, 28'h0008000, 8'h00, 32'h12345678, 4'hF);

        // Verify Wishbone transaction proceeds normally
        @(posedge clk);
        while (!o_wb_cyc) begin
            @(posedge clk);
        end

        // Complete Wishbone transaction
        i_wb_ack = 1'b1;
        @(posedge clk);
        i_wb_ack = 1'b0;

        // Check AXI response
        i_axi_bready = 1'b1;
        @(posedge clk);
        while (!o_axi_bvalid) begin
            @(posedge clk);
        end
        if (o_axi_bresp !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_RESET] Unexpected bresp after reset release (got %b)", o_axi_bresp);
        end
        i_axi_bready = 1'b0;

        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
