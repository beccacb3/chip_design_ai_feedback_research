module tb_REQ_RESET;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Derived constants
    localparam STRB_WIDTH = C_AXI_DATA_WIDTH / 8;

    // Clock and reset
    reg i_axi_clk;
    reg i_axi_reset_n;

    // AXI write address channel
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
    reg  [C_AXI_DATA_WIDTH-1:0] i_axi_wdata;
    reg  [STRB_WIDTH-1:0]       i_axi_wstrb;
    reg                         i_axi_wlast;
    reg                         i_axi_wvalid;

    // AXI write response channel
    reg                         i_axi_bready;

    // Wishbone inputs
    reg                         i_wb_ack;
    reg                         i_wb_stall;
    reg                         i_wb_err;

    // DUT outputs
    wire                        o_axi_awready;
    wire                        o_axi_wready;
    wire [C_AXI_ID_WIDTH-1:0]   o_axi_bid;
    wire [1:0]                  o_axi_bresp;
    wire                        o_axi_bvalid;
    wire                        o_wb_cyc;
    wire                        o_wb_stb;
    wire [(AW-1):0]             o_wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] o_wb_data;
    wire [STRB_WIDTH-1:0]       o_wb_sel;

    // DUT instantiation
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH  (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW              (AW),
        .LGFIFO          (LGFIFO)
    ) dut (
        .i_axi_clk     (i_axi_clk),
        .i_axi_reset_n (i_axi_reset_n),
        .o_axi_awready (o_axi_awready),
        .i_axi_awid    (i_axi_awid),
        .i_axi_awaddr  (i_axi_awaddr),
        .i_axi_awlen   (i_axi_awlen),
        .i_axi_awsize  (i_axi_awsize),
        .i_axi_awburst (i_axi_awburst),
        .i_axi_awlock  (i_axi_awlock),
        .i_axi_awcache (i_axi_awcache),
        .i_axi_awprot  (i_axi_awprot),
        .i_axi_awqos   (i_axi_awqos),
        .i_axi_awvalid (i_axi_awvalid),
        .o_axi_wready  (o_axi_wready),
        .i_axi_wdata   (i_axi_wdata),
        .i_axi_wstrb   (i_axi_wstrb),
        .i_axi_wlast   (i_axi_wlast),
        .i_axi_wvalid  (i_axi_wvalid),
        .o_axi_bid     (o_axi_bid),
        .o_axi_bresp   (o_axi_bresp),
        .o_axi_bvalid  (o_axi_bvalid),
        .i_axi_bready  (i_axi_bready),
        .o_wb_cyc      (o_wb_cyc),
        .o_wb_stb      (o_wb_stb),
        .o_wb_addr     (o_wb_addr),
        .o_wb_data     (o_wb_data),
        .o_wb_sel      (o_wb_sel),
        .i_wb_ack      (i_wb_ack),
        .i_wb_stall    (i_wb_stall),
        .i_wb_err      (i_wb_err)
    );

    // Clock generation
    always #5 i_axi_clk = ~i_axi_clk;

    // Task to apply reset and wait for DUT to settle
    task apply_reset;
        begin
            i_axi_reset_n = 1'b0;
            // Wait multiple clock edges to ensure DUT samples reset and updates outputs
            repeat(5) @(posedge i_axi_clk);
        end
    endtask

    // Task to release reset and wait for DUT to settle
    task release_reset;
        begin
            i_axi_reset_n = 1'b1;
            // Wait multiple clock edges for DUT to exit reset cleanly
            repeat(5) @(posedge i_axi_clk);
        end
    endtask

    // Task to initialize all inputs to inactive/default values
    task init_inputs;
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

    // Task to check all outputs are at reset values
    task check_reset_values;
        begin
            // AXI ready signals: during reset they should be low (inactive)
            if (o_axi_awready !== 1'b0)
                $fatal(1, "FAIL: [REQ_RESET] o_axi_awready not 0 during reset, got %b", o_axi_awready);
            if (o_axi_wready !== 1'b0)
                $fatal(1, "FAIL: [REQ_RESET] o_axi_wready not 0 during reset, got %b", o_axi_wready);

            // AXI response channel
            if (o_axi_bvalid !== 1'b0)
                $fatal(1, "FAIL: [REQ_RESET] o_axi_bvalid not 0 during reset, got %b", o_axi_bvalid);
            if (o_axi_bid !== '0)
                $fatal(1, "FAIL: [REQ_RESET] o_axi_bid not 0 during reset, got %h", o_axi_bid);
            if (o_axi_bresp !== 2'b00)
                $fatal(1, "FAIL: [REQ_RESET] o_axi_bresp not 0 during reset, got %b", o_axi_bresp);

            // Wishbone control signals
            if (o_wb_cyc !== 1'b0)
                $fatal(1, "FAIL: [REQ_RESET] o_wb_cyc not 0 during reset, got %b", o_wb_cyc);
            if (o_wb_stb !== 1'b0)
                $fatal(1, "FAIL: [REQ_RESET] o_wb_stb not 0 during reset, got %b", o_wb_stb);

            // Wishbone data/address/sel: spec says "cleared to reset values"
            if (o_wb_addr !== '0)
                $fatal(1, "FAIL: [REQ_RESET] o_wb_addr not 0 during reset, got %h", o_wb_addr);
            if (o_wb_data !== '0)
                $fatal(1, "FAIL: [REQ_RESET] o_wb_data not 0 during reset, got %h", o_wb_data);
            if (o_wb_sel !== '0)
                $fatal(1, "FAIL: [REQ_RESET] o_wb_sel not 0 during reset, got %b", o_wb_sel);
        end
    endtask

    // Task to drive a complete AXI write transaction (address + data) to fill internal state
    task drive_axi_write;
        input [C_AXI_ID_WIDTH-1:0]   awid;
        input [C_AXI_ADDR_WIDTH-1:0] awaddr;
        input [7:0]                  awlen;
        input [C_AXI_DATA_WIDTH-1:0] wdata;
        input [STRB_WIDTH-1:0]       wstrb;
        begin
            // Drive address
            i_axi_awid    = awid;
            i_axi_awaddr  = awaddr;
            i_axi_awlen   = awlen;
            i_axi_awsize  = 3'b010;  // 4 bytes
            i_axi_awburst = 2'b01;   // INCR
            i_axi_awlock  = 1'b0;
            i_axi_awcache = 4'b0;
            i_axi_awprot  = 3'b0;
            i_axi_awqos   = 4'b0;
            i_axi_awvalid = 1'b1;

            // Wait for awready
            while (!o_axi_awready) @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            i_axi_awvalid = 1'b0;

            // Drive data
            i_axi_wdata  = wdata;
            i_axi_wstrb  = wstrb;
            i_axi_wlast  = 1'b1;
            i_axi_wvalid = 1'b1;

            // Wait for wready
            while (!o_axi_wready) @(posedge i_axi_clk);
            @(posedge i_axi_clk);
            i_axi_wvalid = 1'b0;
            i_axi_wlast  = 1'b0;
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        i_axi_clk = 1'b0;
        init_inputs();

        // ============================================
        // SCENARIO 1: reset_asserted
        // ============================================
        $display("Starting RESET ASSERTED scenario");

        // Apply reset and wait for DUT to settle
        apply_reset();

        // Check all outputs during reset (after DUT has had time to update)
        check_reset_values();

        // While reset is still asserted, try to drive some AXI activity
        // to verify reset takes precedence over concurrent operations.
        i_axi_awvalid = 1'b1;
        i_axi_wvalid  = 1'b1;
        i_axi_wlast   = 1'b1;
        i_axi_bready  = 1'b1;
        i_wb_ack      = 1'b1;
        i_wb_stall    = 1'b0;
        i_wb_err      = 1'b0;

        // Wait multiple clock edges with reset still asserted and inputs active
        repeat(5) @(posedge i_axi_clk);

        // Outputs must still be at reset values despite input activity
        check_reset_values();

        // Clear inputs
        init_inputs();

        $display("RESET ASSERTED scenario passed");

        // ============================================
        // SCENARIO 2: reset_release
        // ============================================
        $display("Starting RESET RELEASE scenario");

        // First, release reset to start from a clean state
        release_reset();

        // Drive a write transaction to populate internal FIFOs
        drive_axi_write(6'h01, 28'h000_1000, 8'h00, 32'hDEAD_BEEF, 4'b1111);

        // Let some cycles pass to allow internal state to develop
        repeat(5) @(posedge i_axi_clk);

        // Now assert reset while internal state is non-zero
        apply_reset();

        // Check reset values again (reset must clear all internal state)
        check_reset_values();

        // Release reset and verify module can operate normally afterwards
        release_reset();

        // After reset release, outputs should be in a clean state.
        // Verify that o_wb_cyc and o_wb_stb are low (no lingering transaction).
        if (o_wb_cyc !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] o_wb_cyc not 0 after reset release, got %b", o_wb_cyc);
        if (o_wb_stb !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] o_wb_stb not 0 after reset release, got %b", o_wb_stb);
        if (o_axi_bvalid !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] o_axi_bvalid not 0 after reset release, got %b", o_axi_bvalid);

        // Drive a new transaction to confirm module is functional after reset
        drive_axi_write(6'h02, 28'h000_2000, 8'h00, 32'hCAFE_BABE, 4'b1111);

        // Check that Wishbone transaction starts (o_wb_cyc asserted)
        // Give some time for the module to process
        repeat(5) @(posedge i_axi_clk);
        if (o_wb_cyc !== 1'b1)
            $fatal(1, "FAIL: [REQ_RESET] o_wb_cyc not asserted after post-reset transaction");

        // Complete the Wishbone transaction
        i_wb_ack = 1'b1;
        @(posedge i_axi_clk);
        i_wb_ack = 1'b0;

        // Check AXI response
        i_axi_bready = 1'b1;
        repeat(5) @(posedge i_axi_clk);
        if (o_axi_bvalid !== 1'b1)
            $fatal(1, "FAIL: [REQ_RESET] o_axi_bvalid not asserted after post-reset transaction completion");
        if (o_axi_bresp !== 2'b00)
            $fatal(1, "FAIL: [REQ_RESET] o_axi_bresp not OK after post-reset transaction, got %b", o_axi_bresp);

        $display("RESET RELEASE scenario passed");

        // ============================================
        // ALL TESTS PASSED
        // ============================================
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
