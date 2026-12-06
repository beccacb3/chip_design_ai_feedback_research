`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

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

    // Task to apply reset
    task apply_reset;
        i_axi_reset_n = 1'b0;
        @(posedge i_axi_clk);
        @(posedge i_axi_clk);
        @(posedge i_axi_clk);
    endtask

    // Task to release reset
    task release_reset;
        i_axi_reset_n = 1'b1;
        @(posedge i_axi_clk);
    endtask

    // Task to initialize all inputs to inactive/default values
    task init_inputs;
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
    endtask

    // Task to check all outputs are at reset values
    task check_reset_values;
        // AXI ready signals: during reset they should be low (inactive)
        if (o_axi_awready !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_awready not 0 during reset, got %b", o_axi_awready); end
        if (o_axi_wready !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_wready not 0 during reset, got %b", o_axi_wready); end

        // AXI response channel
        if (o_axi_bvalid !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_bvalid not 0 during reset, got %b", o_axi_bvalid); end
        if (o_axi_bid !== '0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_bid not 0 during reset, got %h", o_axi_bid); end
        if (o_axi_bresp !== 2'b00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_bresp not 0 during reset, got %b", o_axi_bresp); end

        // Wishbone control signals
        if (o_wb_cyc !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_cyc not 0 during reset, got %b", o_wb_cyc); end
        if (o_wb_stb !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_stb not 0 during reset, got %b", o_wb_stb); end

        // Wishbone data/address/sel: spec says "cleared to reset values"
        if (o_wb_addr !== '0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_addr not 0 during reset, got %h", o_wb_addr); end
        if (o_wb_data !== '0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_data not 0 during reset, got %h", o_wb_data); end
        if (o_wb_sel !== '0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_sel not 0 during reset, got %b", o_wb_sel); end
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

        // Apply reset
        apply_reset();

        // Check all outputs during reset
        check_reset_values();

        // While reset is still asserted, try to drive some AXI activity
        // to verify reset takes precedence.
        i_axi_awvalid = 1'b1;
        i_axi_wvalid  = 1'b1;
        i_axi_wlast   = 1'b1;
        i_axi_bready  = 1'b1;
        i_wb_ack      = 1'b1;
        i_wb_stall    = 1'b0;
        i_wb_err      = 1'b0;

        @(posedge i_axi_clk);
        @(posedge i_axi_clk);

        // Outputs must still be at reset values despite input activity
        check_reset_values();

        // Clear inputs
        init_inputs();

        $display("RESET ASSERTED scenario passed");

        // ============================================
        // SCENARIO 2: reset_release
        // ============================================
        $display("Starting RESET RELEASE scenario");

        // First, apply reset and drive some transactions to fill internal state
        // before reset, to ensure reset clears everything.
        apply_reset();
        release_reset();

        // Drive a write transaction to populate internal FIFOs
        drive_axi_write(6'h01, 28'h000_1000, 8'h00, 32'hDEAD_BEEF, 4'b1111);

        // Let some cycles pass to allow internal state to develop
        repeat(3) @(posedge i_axi_clk);

        // Now assert reset while internal state is non-zero
        apply_reset();

        // Check reset values again
        check_reset_values();

        // Release reset and verify module can operate normally afterwards
        release_reset();

        // After reset release, outputs should be in a clean state.
        // Verify that o_wb_cyc and o_wb_stb are low (no lingering transaction).
        if (o_wb_cyc !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_cyc not 0 after reset release, got %b", o_wb_cyc); end
        if (o_wb_stb !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_stb not 0 after reset release, got %b", o_wb_stb); end
        if (o_axi_bvalid !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_bvalid not 0 after reset release, got %b", o_axi_bvalid); end

        // Drive a new transaction to confirm module is functional after reset
        drive_axi_write(6'h02, 28'h000_2000, 8'h00, 32'hCAFE_BABE, 4'b1111);

        // Check that Wishbone transaction starts (o_wb_cyc asserted)
        // Give some time for the module to process
        repeat(2) @(posedge i_axi_clk);
        if (o_wb_cyc !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_wb_cyc not asserted after post-reset transaction"); end

        // Complete the Wishbone transaction
        i_wb_ack = 1'b1;
        @(posedge i_axi_clk);
        i_wb_ack = 1'b0;

        // Check AXI response
        i_axi_bready = 1'b1;
        repeat(2) @(posedge i_axi_clk);
        if (o_axi_bvalid !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_bvalid not asserted after post-reset transaction completion"); end
        if (o_axi_bresp !== 2'b00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] o_axi_bresp not OK after post-reset transaction, got %b", o_axi_bresp); end

        $display("RESET RELEASE scenario passed");

        // ============================================
        // ALL TESTS PASSED
        // ============================================
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_AXI_W_CHANNEL =====
// Testbench for REQ_AXI_W_CHANNEL
// Verifies AXI write data channel handshake, data capture, FIFO behavior, and backpressure
module tb_REQ_AXI_W_CHANNEL;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;
    localparam FIFO_DEPTH       = 1 << LGFIFO;  // 16 entries

    // Derived constants
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8;  // 4

    // Clock and reset
    reg clk;
    reg rst_n;

    // AXI write address channel
    wire                    o_axi_awready;
    reg  [C_AXI_ID_WIDTH-1:0] i_axi_awid;
    reg  [C_AXI_ADDR_WIDTH-1:0] i_axi_awaddr;
    reg  [7:0]               i_axi_awlen;
    reg  [2:0]               i_axi_awsize;
    reg  [1:0]               i_axi_awburst;
    reg  [0:0]               i_axi_awlock;
    reg  [3:0]               i_axi_awcache;
    reg  [2:0]               i_axi_awprot;
    reg  [3:0]               i_axi_awqos;
    reg                      i_axi_awvalid;

    // AXI write data channel
    wire                     o_axi_wready;
    reg  [C_AXI_DATA_WIDTH-1:0] i_axi_wdata;
    reg  [DATA_BYTES-1:0]    i_axi_wstrb;
    reg                      i_axi_wlast;
    reg                      i_axi_wvalid;

    // AXI write response channel
    wire [C_AXI_ID_WIDTH-1:0] o_axi_bid;
    wire [1:0]               o_axi_bresp;
    wire                     o_axi_bvalid;
    reg                      i_axi_bready;

    // Wishbone interface
    wire                     o_wb_cyc;
    wire                     o_wb_stb;
    wire [(AW-1):0]          o_wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] o_wb_data;
    wire [DATA_BYTES-1:0]    o_wb_sel;
    reg                      i_wb_ack;
    reg                      i_wb_stall;
    reg                      i_wb_err;

    // DUT instantiation
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH  (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW              (AW),
        .LGFIFO          (LGFIFO)
    ) dut (
        .i_axi_clk      (clk),
        .i_axi_reset_n  (rst_n),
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

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Task: apply reset
    task automatic apply_reset;
        rst_n <= 1'b0;
        i_axi_awvalid <= 1'b0;
        i_axi_wvalid  <= 1'b0;
        i_axi_bready  <= 1'b0;
        i_wb_ack      <= 1'b0;
        i_wb_stall    <= 1'b0;
        i_wb_err      <= 1'b0;
        i_axi_awid    <= '0;
        i_axi_awaddr  <= '0;
        i_axi_awlen   <= '0;
        i_axi_awsize  <= '0;
        i_axi_awburst <= '0;
        i_axi_awlock  <= '0;
        i_axi_awcache <= '0;
        i_axi_awprot  <= '0;
        i_axi_awqos   <= '0;
        i_axi_wdata   <= '0;
        i_axi_wstrb   <= '0;
        i_axi_wlast   <= 1'b0;
        repeat(5) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: wait for wready to be asserted (with timeout)
    task automatic wait_wready;
        integer timeout;
        timeout = 0;
        while (!o_axi_wready && timeout < 200) begin
            @(posedge clk);
            timeout++;
        end
        if (timeout >= 200) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Timeout waiting for o_axi_wready"); end
        end
    endtask

    // Task: drive a single AXI write data beat and check handshake
    // Returns 1 if handshake occurred, 0 if not (timeout)
    task automatic drive_w_beat(
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb,
        input                        last,
        input                        check_handshake,
        output logic                 handshake_ok
    );
        integer timeout;
        logic  done;
        i_axi_wdata <= data;
        i_axi_wstrb <= strb;
        i_axi_wlast <= last;
        i_axi_wvalid <= 1'b1;
        handshake_ok = 1'b0;
        done = 1'b0;
        timeout = 0;
        // Wait for handshake or timeout using for loop (no break)
        for (timeout = 0; timeout < 100; timeout++) begin
            @(posedge clk);
            if (!done && o_axi_wready && i_axi_wvalid) begin
                handshake_ok = 1'b1;
                done = 1'b1;
            end
        end
        i_axi_wvalid <= 1'b0;
        if (check_handshake && !handshake_ok) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_handshake did not occur within timeout"); end
        end
    endtask

    // Task: drain Wishbone side to make room in FIFOs
    // Accepts a Wishbone transaction by asserting ack
    task automatic drain_wb_beat;
        @(posedge clk);
        // Wait for a valid Wishbone cycle with strobe
        while (!(o_wb_cyc && o_wb_stb)) begin
            @(posedge clk);
        end
        // Acknowledge it
        i_wb_ack <= 1'b1;
        @(posedge clk);
        i_wb_ack <= 1'b0;
    endtask

    // Task: drive an AXI write address transaction
    task automatic drive_aw(
        input [C_AXI_ID_WIDTH-1:0]   awid,
        input [C_AXI_ADDR_WIDTH-1:0] awaddr,
        input [7:0]                  awlen,
        input [2:0]                  awsize,
        input [1:0]                  awburst
    );
        i_axi_awid    <= awid;
        i_axi_awaddr  <= awaddr;
        i_axi_awlen   <= awlen;
        i_axi_awsize  <= awsize;
        i_axi_awburst <= awburst;
        i_axi_awlock  <= 1'b0;
        i_axi_awcache <= 4'h0;
        i_axi_awprot  <= 3'h0;
        i_axi_awqos   <= 4'h0;
        i_axi_awvalid <= 1'b1;

        // Wait for address handshake
        while (!(o_axi_awready && i_axi_awvalid)) begin
            @(posedge clk);
        end
        @(posedge clk);
        i_axi_awvalid <= 1'b0;
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        clk = 1'b0;
        rst_n = 1'b0;

        // Apply reset
        apply_reset();

        // ---------------------------------------------------------------
        // Test 1: w_handshake - basic handshake check
        // ---------------------------------------------------------------
        $display("Test 1: w_handshake");
        begin
            logic handshake_ok;
            // Ensure wready is high (FIFO not full, no backpressure)
            wait_wready();
            // Drive a single data beat with wlast=1
            drive_w_beat(32'hA5A5A5A5, 4'hF, 1'b1, 1'b1, handshake_ok);
            if (!handshake_ok) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_handshake failed"); end
            end
            // Drain the Wishbone side to clear FIFO
            drain_wb_beat();
            $display("Test 1 PASSED");
        end

        // ---------------------------------------------------------------
        // Test 2: w_data_nonzero - verify non-zero data captured
        // ---------------------------------------------------------------
        $display("Test 2: w_data_nonzero");
        begin
            logic handshake_ok;
            logic [C_AXI_DATA_WIDTH-1:0] expected_data;
            logic [DATA_BYTES-1:0]       expected_strb;

            expected_data = 32'hDEADBEEF;
            expected_strb = 4'b1011;

            // Drive an AXI write address
            drive_aw(6'h01, 28'h0001000, 8'h00, 3'b010, 2'b01);

            // Now drive data
            wait_wready();
            drive_w_beat(expected_data, expected_strb, 1'b1, 1'b1, handshake_ok);
            if (!handshake_ok) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_nonzero handshake failed"); end
            end

            // Wait for Wishbone transaction and check data
            while (!(o_wb_cyc && o_wb_stb)) begin
                @(posedge clk);
            end
            // Check data and strobes on Wishbone side
            if (o_wb_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_nonzero: expected wb_data=0x%08h, got 0x%08h",
                       expected_data, o_wb_data); end
            end
            if (o_wb_sel !== expected_strb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_nonzero: expected wb_sel=0x%h, got 0x%h",
                       expected_strb, o_wb_sel); end
            end
            // Acknowledge
            i_wb_ack <= 1'b1;
            @(posedge clk);
            i_wb_ack <= 1'b0;
            $display("Test 2 PASSED");
        end

        // ---------------------------------------------------------------
        // Test 3: w_data_zero - verify zero data captured
        // ---------------------------------------------------------------
        $display("Test 3: w_data_zero");
        begin
            logic handshake_ok;
            logic [C_AXI_DATA_WIDTH-1:0] expected_data;
            logic [DATA_BYTES-1:0]       expected_strb;

            expected_data = 32'h00000000;
            expected_strb = 4'h0;  // all strobes low

            // Drive address
            drive_aw(6'h02, 28'h0002000, 8'h00, 3'b010, 2'b01);

            wait_wready();
            drive_w_beat(expected_data, expected_strb, 1'b1, 1'b1, handshake_ok);
            if (!handshake_ok) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_zero handshake failed"); end
            end

            while (!(o_wb_cyc && o_wb_stb)) begin
                @(posedge clk);
            end
            if (o_wb_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_zero: expected wb_data=0x%08h, got 0x%08h",
                       expected_data, o_wb_data); end
            end
            if (o_wb_sel !== expected_strb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_zero: expected wb_sel=0x%h, got 0x%h",
                       expected_strb, o_wb_sel); end
            end
            i_wb_ack <= 1'b1;
            @(posedge clk);
            i_wb_ack <= 1'b0;
            $display("Test 3 PASSED");
        end

        // ---------------------------------------------------------------
        // Test 4: w_fifo_not_full - verify FIFO does not overflow
        // ---------------------------------------------------------------
        $display("Test 4: w_fifo_not_full");
        begin
            logic handshake_ok;
            integer i;
            // Send an address with a burst length that fills the FIFO
            drive_aw(6'h03, 28'h0003000, 8'h0F, 3'b010, 2'b01);

            // Send data beats until FIFO is full
            // The FIFO depth is 16. We'll try to send 20 beats.
            // After FIFO is full, wready should deassert.
            for (i = 0; i < 20; i++) begin
                // Only wait for wready if we expect it to be high
                // For beats beyond FIFO_DEPTH, wready should be low
                if (i < FIFO_DEPTH) begin
                    wait_wready();
                end else begin
                    // After FIFO is full, wready should be low
                    // Wait a cycle and check
                    @(posedge clk);
                    if (o_axi_wready) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_fifo_not_full: wready should be low when FIFO full (beat %0d)", i); end
                    end
                    // Drain one beat to make room before sending next
                    drain_wb_beat();
                    // Now wready should be high again
                    wait_wready();
                end
                drive_w_beat(32'h1000 + i, 4'hF, (i == 19), 1'b1, handshake_ok);
                if (!handshake_ok) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_fifo_not_full: handshake failed on beat %0d", i); end
                end
            end
            // Drain remaining beats
            for (i = 0; i < FIFO_DEPTH; i++) begin
                drain_wb_beat();
            end
            $display("Test 4 PASSED");
        end

        // ---------------------------------------------------------------
        // Test 5: w_backpressure - verify backpressure when wready low
        // ---------------------------------------------------------------
        $display("Test 5: w_backpressure");
        begin
            logic handshake_ok;
            integer i;
            // Fill FIFO completely to force wready low
            drive_aw(6'h04, 28'h0004000, 8'h0F, 3'b010, 2'b01);

            // Send FIFO_DEPTH beats without draining
            for (i = 0; i < FIFO_DEPTH; i++) begin
                wait_wready();
                drive_w_beat(32'h2000 + i, 4'hF, (i == FIFO_DEPTH-1), 1'b1, handshake_ok);
                if (!handshake_ok) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure: handshake failed on beat %0d", i); end
                end
            end

            // Now wready should be low (FIFO full)
            @(posedge clk);
            if (o_axi_wready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure: wready should be low when FIFO full"); end
            end

            // Attempt to drive another beat - should not be accepted
            i_axi_wdata  <= 32'hBADF00D;
            i_axi_wstrb  <= 4'hF;
            i_axi_wlast  <= 1'b1;
            i_axi_wvalid <= 1'b1;
            @(posedge clk);
            // Check that no handshake occurred (wready low)
            if (o_axi_wready && i_axi_wvalid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure: handshake occurred when FIFO should be full"); end
            end
            i_axi_wvalid <= 1'b0;

            // Drain one beat and verify wready goes high again
            drain_wb_beat();
            @(posedge clk);
            if (!o_axi_wready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure: wready should be high after draining one beat"); end
            end

            // Drain remaining beats
            for (i = 0; i < FIFO_DEPTH - 1; i++) begin
                drain_wb_beat();
            end
            $display("Test 5 PASSED");
        end

        // ---------------------------------------------------------------
        // All tests passed
        // ---------------------------------------------------------------
        $display("PASS: [REQ_AXI_W_CHANNEL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WB_TRANSACTION_PROGRESS =====
module tb_REQ_WB_TRANSACTION_PROGRESS;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Derived constants
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8; // 4

    // Clock and reset
    reg clk;
    reg rst_n;

    // AXI write address channel
    reg  [C_AXI_ID_WIDTH-1:0]   axi_awid;
    reg  [C_AXI_ADDR_WIDTH-1:0] axi_awaddr;
    reg  [7:0]                  axi_awlen;
    reg  [2:0]                  axi_awsize;
    reg  [1:0]                  axi_awburst;
    reg  [0:0]                  axi_awlock;
    reg  [3:0]                  axi_awcache;
    reg  [2:0]                  axi_awprot;
    reg  [3:0]                  axi_awqos;
    reg                         axi_awvalid;
    wire                        axi_awready;

    // AXI write data channel
    reg  [C_AXI_DATA_WIDTH-1:0] axi_wdata;
    reg  [DATA_BYTES-1:0]       axi_wstrb;
    reg                         axi_wlast;
    reg                         axi_wvalid;
    wire                        axi_wready;

    // AXI write response channel
    wire [C_AXI_ID_WIDTH-1:0]   axi_bid;
    wire [1:0]                  axi_bresp;
    wire                        axi_bvalid;
    reg                         axi_bready;

    // Wishbone interface
    wire                        wb_cyc;
    wire                        wb_stb;
    wire [(AW-1):0]             wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] wb_data;
    wire [DATA_BYTES-1:0]       wb_sel;
    reg                         wb_ack;
    reg                         wb_stall;
    reg                         wb_err;

    // DUT instantiation
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH  (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW              (AW),
        .LGFIFO          (LGFIFO)
    ) dut (
        .i_axi_clk      (clk),
        .i_axi_reset_n  (rst_n),
        .o_axi_awready  (axi_awready),
        .i_axi_awid     (axi_awid),
        .i_axi_awaddr   (axi_awaddr),
        .i_axi_awlen    (axi_awlen),
        .i_axi_awsize   (axi_awsize),
        .i_axi_awburst  (axi_awburst),
        .i_axi_awlock   (axi_awlock),
        .i_axi_awcache  (axi_awcache),
        .i_axi_awprot   (axi_awprot),
        .i_axi_awqos    (axi_awqos),
        .i_axi_awvalid  (axi_awvalid),
        .o_axi_wready   (axi_wready),
        .i_axi_wdata    (axi_wdata),
        .i_axi_wstrb    (axi_wstrb),
        .i_axi_wlast    (axi_wlast),
        .i_axi_wvalid   (axi_wvalid),
        .o_axi_bid      (axi_bid),
        .o_axi_bresp    (axi_bresp),
        .o_axi_bvalid   (axi_bvalid),
        .i_axi_bready   (axi_bready),
        .o_wb_cyc       (wb_cyc),
        .o_wb_stb       (wb_stb),
        .o_wb_addr      (wb_addr),
        .o_wb_data      (wb_data),
        .o_wb_sel       (wb_sel),
        .i_wb_ack       (wb_ack),
        .i_wb_stall     (wb_stall),
        .i_wb_err       (wb_err)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task: Apply reset
    task apply_reset();
        rst_n <= 1'b0;
        axi_awvalid <= 1'b0;
        axi_wvalid  <= 1'b0;
        axi_bready  <= 1'b0;
        wb_ack      <= 1'b0;
        wb_stall    <= 1'b0;
        wb_err      <= 1'b0;
        repeat(4) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: Send a single AXI write transaction (burst length = 0)
    task send_axi_write(
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb
    );
        // Wait for AW ready
        axi_awvalid <= 1'b1;
        axi_awaddr  <= addr;
        axi_awlen   <= 8'd0;
        axi_awsize  <= 3'd2; // 4 bytes
        axi_awburst <= 2'b01; // INCR
        axi_awid    <= 6'h01;
        do begin
            @(posedge clk);
        end while (!axi_awready);
        axi_awvalid <= 1'b0;

        // Wait for W ready
        axi_wvalid <= 1'b1;
        axi_wdata  <= data;
        axi_wstrb  <= strb;
        axi_wlast  <= 1'b1;
        do begin
            @(posedge clk);
        end while (!axi_wready);
        axi_wvalid <= 1'b0;
        axi_wlast  <= 1'b0;
    endtask

    // Task: Wait for Wishbone cycle to start (wb_cyc and wb_stb asserted)
    task wait_wb_cycle_start();
        do begin
            @(posedge clk);
        end while (!(wb_cyc && wb_stb));
    endtask

    // Task: Wait for Wishbone cycle to end (wb_cyc deasserted)
    task wait_wb_cycle_end();
        do begin
            @(posedge clk);
        end while (wb_cyc);
    endtask

    // Task: Consume AXI response
    task consume_axi_response();
        axi_bready <= 1'b1;
        do begin
            @(posedge clk);
        end while (!axi_bvalid);
        axi_bready <= 1'b0;
    endtask

    // -----------------------------------------------------------------------
    // Test: wb_ack_received
    // Description: Assert wb_ack during a Wishbone transaction and verify
    //              that the cycle ends properly.
    // -----------------------------------------------------------------------
    task test_wb_ack_received();
        $display("Running test_wb_ack_received...");
        apply_reset();

        // Send one AXI write
        send_axi_write(28'h0000_0100, 32'hDEAD_BEEF, 4'hF);

        // Wait for Wishbone cycle to start
        wait_wb_cycle_start();

        // Assert ack (no stall)
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Cycle should end after ack
        wait_wb_cycle_end();

        // Consume AXI response
        consume_axi_response();

        $display("PASS: wb_ack_received");
    endtask

    // -----------------------------------------------------------------------
    // Test: wb_stall_active
    // Description: Assert wb_stall BEFORE the Wishbone transaction starts,
    //              then verify that stb remains asserted while stalled.
    // -----------------------------------------------------------------------
    task test_wb_stall_active();
        integer stall_cycles;
        $display("Running test_wb_stall_active...");
        apply_reset();

        // Assert stall BEFORE sending the AXI write, so the DUT sees stall
        // when it first asserts wb_stb.
        wb_stall <= 1'b1;

        // Send one AXI write
        send_axi_write(28'h0000_0200, 32'hCAFE_BABE, 4'hF);

        // Wait for Wishbone cycle to start (wb_cyc && wb_stb)
        wait_wb_cycle_start();

        // Verify stb is asserted during stall for several cycles
        for (stall_cycles = 0; stall_cycles < 3; stall_cycles = stall_cycles + 1) begin
            @(posedge clk);
            if (!wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb deasserted during stall"); end
            end
        end

        // Release stall and assert ack
        wb_stall <= 1'b0;
        wb_ack   <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Cycle should end
        wait_wb_cycle_end();

        // Consume AXI response
        consume_axi_response();

        $display("PASS: wb_stall_active");
    endtask

    // -----------------------------------------------------------------------
    // Test: wb_no_stall
    // Description: Verify that when no stall is asserted, the transaction
    //              completes normally with ack.
    // -----------------------------------------------------------------------
    task test_wb_no_stall();
        $display("Running test_wb_no_stall...");
        apply_reset();

        // Send one AXI write
        send_axi_write(28'h0000_0300, 32'h1234_5678, 4'hF);

        // Wait for Wishbone cycle to start
        wait_wb_cycle_start();

        // No stall, assert ack immediately
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Cycle should end
        wait_wb_cycle_end();

        // Consume AXI response
        consume_axi_response();

        $display("PASS: wb_no_stall");
    endtask

    // -----------------------------------------------------------------------
    // Test: wb_neck_advance
    // Description: Verify that the neck pointer advances when the slave
    //              accepts the transfer (no stall) and data is available.
    //              This is tested by sending multiple AXI writes and observing
    //              that each Wishbone transaction completes.
    // -----------------------------------------------------------------------
    task test_wb_neck_advance();
        $display("Running test_wb_neck_advance...");
        apply_reset();

        // Send first AXI write
        send_axi_write(28'h0000_0400, 32'hAAAA_AAAA, 4'hF);

        // Wait for first Wishbone cycle to start
        wait_wb_cycle_start();

        // Complete first transaction
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        wait_wb_cycle_end();
        consume_axi_response();

        // Send second AXI write
        send_axi_write(28'h0000_0404, 32'hBBBB_BBBB, 4'hF);

        // Wait for second Wishbone cycle to start
        wait_wb_cycle_start();

        // Complete second transaction
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
        wait_wb_cycle_end();
        consume_axi_response();

        $display("PASS: wb_neck_advance");
    endtask

    // -----------------------------------------------------------------------
    // Test: wb_cycle_end
    // Description: Verify that wb_cyc is deasserted after the last transfer
    //              in a transaction completes.
    // -----------------------------------------------------------------------
    task test_wb_cycle_end();
        $display("Running test_wb_cycle_end...");
        apply_reset();

        // Send one AXI write
        send_axi_write(28'h0000_0500, 32'hCCCC_CCCC, 4'hF);

        // Wait for Wishbone cycle to start
        wait_wb_cycle_start();

        // Complete transaction
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Wait for cycle to end
        wait_wb_cycle_end();

        // Verify cyc is deasserted
        if (wb_cyc) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_cyc not deasserted after transaction completion"); end
        end

        // Consume AXI response
        consume_axi_response();

        $display("PASS: wb_cycle_end");
    endtask

    // -----------------------------------------------------------------------
    // Test: wb_ack_after_strobe
    // Description: Verify that ack is recognized after stb has been asserted
    //              for some cycles (e.g., after a stall period).
    // -----------------------------------------------------------------------
    task test_wb_ack_after_strobe();
        integer stall_cycles;
        $display("Running test_wb_ack_after_strobe...");
        apply_reset();

        // Assert stall BEFORE sending the AXI write
        wb_stall <= 1'b1;

        // Send one AXI write
        send_axi_write(28'h0000_0600, 32'hDDDD_DDDD, 4'hF);

        // Wait for Wishbone cycle to start
        wait_wb_cycle_start();

        // Verify stb is asserted during stall for a few cycles
        for (stall_cycles = 0; stall_cycles < 2; stall_cycles = stall_cycles + 1) begin
            @(posedge clk);
            if (!wb_stb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] wb_stb deasserted during stall in ack_after_strobe test"); end
            end
        end

        // Release stall and assert ack
        wb_stall <= 1'b0;
        wb_ack   <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Cycle should end
        wait_wb_cycle_end();

        // Consume AXI response
        consume_axi_response();

        $display("PASS: wb_ack_after_strobe");
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------
    initial begin
        clk = 1'b0;
        rst_n = 1'b0;

        // Initialize all inputs
        axi_awvalid = 1'b0;
        axi_wvalid  = 1'b0;
        axi_bready  = 1'b0;
        wb_ack      = 1'b0;
        wb_stall    = 1'b0;
        wb_err      = 1'b0;
        axi_awid    = 6'h00;
        axi_awaddr  = 28'h0000000;
        axi_awlen   = 8'd0;
        axi_awsize  = 3'd0;
        axi_awburst = 2'b00;
        axi_awlock  = 1'b0;
        axi_awcache = 4'h0;
        axi_awprot  = 3'h0;
        axi_awqos   = 4'h0;
        axi_wdata   = 32'h00000000;
        axi_wstrb   = 4'h0;
        axi_wlast   = 1'b0;

        // Run all tests
        test_wb_ack_received();
        test_wb_stall_active();
        test_wb_no_stall();
        test_wb_neck_advance();
        test_wb_cycle_end();
        test_wb_ack_after_strobe();

        $display("PASS: [REQ_WB_TRANSACTION_PROGRESS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WB_ERROR_HANDLING =====
module tb_REQ_WB_ERROR_HANDLING;
    reg __req_done = 1'b0;

    // DUT Parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Derived constants
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8; // 4
    localparam TIMEOUT_CYCLES = 1000;

    // Clock and reset
    reg clk;
    reg rst_n;

    // AXI Write Address Channel
    reg  [C_AXI_ID_WIDTH-1:0]   axi_awid;
    reg  [C_AXI_ADDR_WIDTH-1:0] axi_awaddr;
    reg  [7:0]                  axi_awlen;
    reg  [2:0]                  axi_awsize;
    reg  [1:0]                  axi_awburst;
    reg  [0:0]                  axi_awlock;
    reg  [3:0]                  axi_awcache;
    reg  [2:0]                  axi_awprot;
    reg  [3:0]                  axi_awqos;
    reg                         axi_awvalid;
    wire                        axi_awready;

    // AXI Write Data Channel
    reg  [C_AXI_DATA_WIDTH-1:0] axi_wdata;
    reg  [DATA_BYTES-1:0]       axi_wstrb;
    reg                         axi_wlast;
    reg                         axi_wvalid;
    wire                        axi_wready;

    // AXI Write Response Channel
    wire [C_AXI_ID_WIDTH-1:0]   axi_bid;
    wire [1:0]                  axi_bresp;
    wire                        axi_bvalid;
    reg                         axi_bready;

    // Wishbone Interface
    wire                        wb_cyc;
    wire                        wb_stb;
    wire [AW-1:0]               wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] wb_data;
    wire [DATA_BYTES-1:0]       wb_sel;
    reg                         wb_ack;
    reg                         wb_stall;
    reg                         wb_err;

    // Instantiate DUT
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH  (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW              (AW),
        .LGFIFO          (LGFIFO)
    ) u_dut (
        .i_axi_clk      (clk),
        .i_axi_reset_n  (rst_n),
        .o_axi_awready  (axi_awready),
        .i_axi_awid     (axi_awid),
        .i_axi_awaddr   (axi_awaddr),
        .i_axi_awlen    (axi_awlen),
        .i_axi_awsize   (axi_awsize),
        .i_axi_awburst  (axi_awburst),
        .i_axi_awlock   (axi_awlock),
        .i_axi_awcache  (axi_awcache),
        .i_axi_awprot   (axi_awprot),
        .i_axi_awqos    (axi_awqos),
        .i_axi_awvalid  (axi_awvalid),
        .o_axi_wready   (axi_wready),
        .i_axi_wdata    (axi_wdata),
        .i_axi_wstrb    (axi_wstrb),
        .i_axi_wlast    (axi_wlast),
        .i_axi_wvalid   (axi_wvalid),
        .o_axi_bid      (axi_bid),
        .o_axi_bresp    (axi_bresp),
        .o_axi_bvalid   (axi_bvalid),
        .i_axi_bready   (axi_bready),
        .o_wb_cyc       (wb_cyc),
        .o_wb_stb       (wb_stb),
        .o_wb_addr      (wb_addr),
        .o_wb_data      (wb_data),
        .o_wb_sel       (wb_sel),
        .i_wb_ack       (wb_ack),
        .i_wb_stall     (wb_stall),
        .i_wb_err       (wb_err)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task: Apply reset
    task apply_reset();
        rst_n <= 1'b0;
        axi_awvalid <= 1'b0;
        axi_wvalid  <= 1'b0;
        axi_bready  <= 1'b0;
        wb_ack      <= 1'b0;
        wb_stall    <= 1'b0;
        wb_err      <= 1'b0;
        repeat(4) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: Send a single AXI write transaction (address + data)
    // Returns when both address and data have been accepted
    task send_axi_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb
    );
        integer timeout;
        // Wait for AW ready with timeout
        axi_awid    <= id;
        axi_awaddr  <= addr;
        axi_awlen   <= 8'd0;     // Single beat
        axi_awsize  <= 3'd2;     // 4 bytes
        axi_awburst <= 2'd1;     // INCR
        axi_awlock  <= 1'b0;
        axi_awcache <= 4'd0;
        axi_awprot  <= 3'd0;
        axi_awqos   <= 4'd0;
        axi_awvalid <= 1'b1;
        timeout = 0;
        while (!axi_awready) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Timeout waiting for axi_awready"); end
            end
        end
        axi_awvalid <= 1'b0;

        // Wait for W ready with timeout
        axi_wdata  <= data;
        axi_wstrb  <= strb;
        axi_wlast  <= 1'b1;
        axi_wvalid <= 1'b1;
        timeout = 0;
        while (!axi_wready) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Timeout waiting for axi_wready"); end
            end
        end
        axi_wvalid <= 1'b0;
    endtask

    // Task: Wait for wb_stb to be asserted, with timeout
    task wait_wb_stb();
        integer timeout;
        timeout = 0;
        while (!wb_stb) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Timeout waiting for wb_stb assertion"); end
            end
        end
    endtask

    // Task: Wait for wb_cyc and wb_stb to both deassert, with timeout
    task wait_wb_idle();
        integer timeout;
        timeout = 0;
        while (wb_cyc || wb_stb) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Timeout waiting for wb_cyc/wb_stb deassertion"); end
            end
        end
    endtask

    // Task: Complete a Wishbone transaction with error
    // Asserts wb_err in the same cycle as wb_stb is first seen,
    // then waits for DUT to terminate the cycle.
    task wb_respond_with_error();
        wait_wb_stb();
        // Assert error immediately in the same cycle we see stb
        // Drive on negedge to avoid race with DUT sampling at posedge
        @(negedge clk);
        wb_err <= 1'b1;
        @(negedge clk); // hold for one full cycle
        // Wait for DUT to terminate
        wait_wb_idle();
        // Deassert error after cycle ends
        wb_err <= 1'b0;
    endtask

    // Task: Complete a Wishbone transaction normally (ack)
    // Asserts wb_ack in the same cycle as wb_stb is first seen,
    // then waits for DUT to complete the cycle.
    task wb_respond_with_ack();
        wait_wb_stb();
        // Assert ack immediately in the same cycle we see stb
        @(negedge clk);
        wb_ack <= 1'b1;
        @(negedge clk); // hold for one full cycle
        // Wait for DUT to terminate
        wait_wb_idle();
        wb_ack <= 1'b0;
    endtask

    // Task: Wait for and check AXI response
    task check_axi_response(
        input [C_AXI_ID_WIDTH-1:0] exp_id,
        input [1:0]                exp_resp
    );
        integer timeout;
        // Wait for bvalid with timeout
        timeout = 0;
        while (!axi_bvalid) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Timeout waiting for axi_bvalid"); end
            end
        end
        // Check ID and response
        if (axi_bid !== exp_id) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Response ID mismatch. Expected %0d, got %0d", exp_id, axi_bid); end
        end
        if (axi_bresp !== exp_resp) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] Response BRESP mismatch. Expected %0d, got %0d", exp_resp, axi_bresp); end
        end
        // Accept response
        axi_bready <= 1'b1;
        @(posedge clk);
        axi_bready <= 1'b0;
    endtask

    // Task: Wait for a specified number of cycles and check wb_cyc is NOT asserted
    task check_no_wb_cyc_for_cycles(input integer num_cycles);
        integer i;
        for (i = 0; i < num_cycles; i = i + 1) begin
            @(posedge clk);
            if (wb_cyc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_cyc asserted when it should be inactive (error state)"); end
            end
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        apply_reset();

        // ------------------------------------------------------------
        // Scenario 1: wb_err_during_stb
        // Description: Assert wb_err while wb_stb is active.
        // Expectation: DUT terminates wb_cyc and wb_stb, records error,
        //              and returns error response (SLVERR = 2'b10).
        // ------------------------------------------------------------
        $display("Test: wb_err_during_stb");
        fork
            begin
                send_axi_write(6'd1, 28'h1000, 32'hDEADBEEF, 4'hF);
            end
            begin
                wb_respond_with_error();
            end
        join
        // Check that error response is returned
        check_axi_response(6'd1, 2'b10);
        $display("PASS: wb_err_during_stb");

        // ------------------------------------------------------------
        // Scenario 2: wb_err_during_cycle
        // Description: Assert wb_err while wb_cyc is active but during
        //              a stall condition (wb_stb may remain asserted).
        //              We create a stall, then assert error.
        // Expectation: DUT terminates cycle, records error, returns SLVERR.
        // ------------------------------------------------------------
        $display("Test: wb_err_during_cycle");
        fork
            begin
                send_axi_write(6'd2, 28'h2000, 32'hCAFEBABE, 4'hF);
            end
            begin
                // Wait for stb
                wait_wb_stb();
                // Assert stall to hold the transaction
                @(negedge clk);
                wb_stall <= 1'b1;
                @(negedge clk); // one full cycle with stall
                // Now assert error while stalled (cyc=1, stb=1, stall=1)
                wb_err <= 1'b1;
                @(negedge clk); // hold error for one full cycle
                // Wait for DUT to terminate
                wait_wb_idle();
                wb_err   <= 1'b0;
                wb_stall <= 1'b0;
            end
        join
        check_axi_response(6'd2, 2'b10);
        $display("PASS: wb_err_during_cycle");

        // ------------------------------------------------------------
        // Scenario 3: err_state_active
        // Description: After an error, the DUT enters error state.
        //              While in error state, it must not start a new
        //              Wishbone transaction. We send a new AXI write
        //              and verify that wb_cyc is not asserted until
        //              the error state is cleared (by draining the
        //              error response).
        // ------------------------------------------------------------
        $display("Test: err_state_active");
        // First, cause an error
        fork
            begin
                send_axi_write(6'd3, 28'h3000, 32'h11111111, 4'hF);
            end
            begin
                wb_respond_with_error();
            end
        join
        // Do NOT consume the response yet. Send another write.
        // The DUT should accept the AXI address/data (if FIFO not full)
        // but must NOT assert wb_cyc because error state is active.
        fork
            begin
                // Send second write while error response is pending
                send_axi_write(6'd4, 28'h4000, 32'h22222222, 4'hF);
            end
            begin
                // Monitor wb_cyc: it should NOT assert until error is cleared
                check_no_wb_cyc_for_cycles(20);
            end
        join
        // Now consume the first error response
        check_axi_response(6'd3, 2'b10);
        // After clearing error state, the second transaction should proceed
        // Complete it with ack
        fork
            begin
                wb_respond_with_ack();
            end
            begin
                check_axi_response(6'd4, 2'b00); // OKAY
            end
        join
        $display("PASS: err_state_active");

        // ------------------------------------------------------------
        // Scenario 4: err_state_clear
        // Description: Verify that after the error response is consumed
        //              (bready), the error state is cleared and new
        //              Wishbone transactions can proceed normally.
        // ------------------------------------------------------------
        $display("Test: err_state_clear");
        // Cause error
        fork
            begin
                send_axi_write(6'd5, 28'h5000, 32'h33333333, 4'hF);
            end
            begin
                wb_respond_with_error();
            end
        join
        // Consume error response
        check_axi_response(6'd5, 2'b10);
        // Now send a new write and verify it completes normally
        fork
            begin
                send_axi_write(6'd6, 28'h6000, 32'h44444444, 4'hF);
            end
            begin
                wb_respond_with_ack();
            end
        join
        check_axi_response(6'd6, 2'b00);
        $display("PASS: err_state_clear");

        // ------------------------------------------------------------
        // Additional corner: Multiple errors in succession
        // ------------------------------------------------------------
        $display("Test: multiple_errors");
        // Error 1
        fork
            begin
                send_axi_write(6'd7, 28'h7000, 32'h55555555, 4'hF);
            end
            begin
                wb_respond_with_error();
            end
        join
        check_axi_response(6'd7, 2'b10);
        // Error 2 immediately after
        fork
            begin
                send_axi_write(6'd8, 28'h8000, 32'h66666666, 4'hF);
            end
            begin
                wb_respond_with_error();
            end
        join
        check_axi_response(6'd8, 2'b10);
        // Normal after errors
        fork
            begin
                send_axi_write(6'd9, 28'h9000, 32'h77777777, 4'hF);
            end
            begin
                wb_respond_with_ack();
            end
        join
        check_axi_response(6'd9, 2'b00);
        $display("PASS: multiple_errors");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_WB_ERROR_HANDLING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_AXI_B_CHANNEL =====
module tb_REQ_AXI_B_CHANNEL;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Derived constants
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8; // 4

    // Clock and reset
    reg clk;
    reg rst_n;

    // AXI write address channel
    reg  [C_AXI_ID_WIDTH-1:0]   awid;
    reg  [C_AXI_ADDR_WIDTH-1:0] awaddr;
    reg  [7:0]                  awlen;
    reg  [2:0]                  awsize;
    reg  [1:0]                  awburst;
    reg  [0:0]                  awlock;
    reg  [3:0]                  awcache;
    reg  [2:0]                  awprot;
    reg  [3:0]                  awqos;
    reg                         awvalid;
    wire                        awready;

    // AXI write data channel
    wire                        wready;
    reg  [C_AXI_DATA_WIDTH-1:0] wdata;
    reg  [DATA_BYTES-1:0]       wstrb;
    reg                         wlast;
    reg                         wvalid;

    // AXI write response channel
    wire [C_AXI_ID_WIDTH-1:0]   bid;
    wire [1:0]                  bresp;
    wire                        bvalid;
    reg                         bready;

    // Wishbone interface
    wire                wb_cyc;
    wire                wb_stb;
    wire [AW-1:0]       wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] wb_data;
    wire [DATA_BYTES-1:0]       wb_sel;
    reg                         wb_ack;
    reg                         wb_stall;
    reg                         wb_err;

    // Instantiate DUT
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW             (AW),
        .LGFIFO         (LGFIFO)
    ) dut (
        .i_axi_clk      (clk),
        .i_axi_reset_n  (rst_n),
        .o_axi_awready  (awready),
        .i_axi_awid     (awid),
        .i_axi_awaddr   (awaddr),
        .i_axi_awlen    (awlen),
        .i_axi_awsize   (awsize),
        .i_axi_awburst  (awburst),
        .i_axi_awlock   (awlock),
        .i_axi_awcache  (awcache),
        .i_axi_awprot   (awprot),
        .i_axi_awqos    (awqos),
        .i_axi_awvalid  (awvalid),
        .o_axi_wready   (wready),
        .i_axi_wdata    (wdata),
        .i_axi_wstrb    (wstrb),
        .i_axi_wlast    (wlast),
        .i_axi_wvalid   (wvalid),
        .o_axi_bid      (bid),
        .o_axi_bresp    (bresp),
        .o_axi_bvalid   (bvalid),
        .i_axi_bready   (bready),
        .o_wb_cyc       (wb_cyc),
        .o_wb_stb       (wb_stb),
        .o_wb_addr      (wb_addr),
        .o_wb_data      (wb_data),
        .o_wb_sel       (wb_sel),
        .i_wb_ack       (wb_ack),
        .i_wb_stall     (wb_stall),
        .i_wb_err       (wb_err)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Timeout counter for wait loops
    integer timeout_cnt;

    // Task: apply reset
    task automatic apply_reset();
        clk   = 0;
        rst_n = 0;
        // Initialize all driving signals
        awid    = '0;
        awaddr  = '0;
        awlen   = '0;
        awsize  = '0;
        awburst = '0;
        awlock  = '0;
        awcache = '0;
        awprot  = '0;
        awqos   = '0;
        awvalid = 1'b0;
        wdata   = '0;
        wstrb   = '0;
        wlast   = 1'b0;
        wvalid  = 1'b0;
        bready  = 1'b0;
        wb_ack  = 1'b0;
        wb_stall= 1'b0;
        wb_err  = 1'b0;
        repeat(5) @(posedge clk);
        rst_n = 1;
        repeat(2) @(posedge clk);
    endtask

    // Task: wait for Wishbone cycle to start and complete the handshake
    task automatic complete_wb_transaction(input inject_err);
        timeout_cnt = 0;
        // Wait for wb_cyc and wb_stb to be asserted
        while (!(wb_cyc && wb_stb)) begin
            @(posedge clk);
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > 1000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for wb_cyc && wb_stb"); end
            end
        end

        // Drive acknowledgment. Hold until wb_stb deasserts or for one cycle if no stall.
        wb_ack   = 1'b1;
        wb_err   = inject_err;
        wb_stall = 1'b0;
        @(posedge clk);
        // If wb_stb is still asserted and wb_stall was not asserted by DUT,
        // we may need to hold ack until transfer completes.
        // According to Wishbone spec, slave holds ack until stb deasserts.
        // Wait for wb_stb to deassert (end of cycle) or timeout.
        timeout_cnt = 0;
        while (wb_stb) begin
            @(posedge clk);
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > 100) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for wb_stb deassertion"); end
            end
        end
        wb_ack = 1'b0;
        wb_err = 1'b0;
    endtask

    // Task: drive a single AXI write transaction (address + data) and complete it on Wishbone side
    task automatic drive_single_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb,
        input                        inject_wb_err,
        output [C_AXI_ID_WIDTH-1:0]  exp_id,
        output [1:0]                 exp_resp
    );
        // Drive address
        awid    = id;
        awaddr  = addr;
        awlen   = 8'h00;  // single beat
        awsize  = 3'b010; // 4 bytes
        awburst = 2'b01;  // INCR
        awlock  = 1'b0;
        awcache = 4'h0;
        awprot  = 3'h0;
        awqos   = 4'h0;
        awvalid = 1'b1;

        // Wait for awready with timeout
        timeout_cnt = 0;
        while (!awready) begin
            @(posedge clk);
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > 1000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for awready"); end
            end
        end
        awvalid = 1'b0;

        // Drive data
        wdata  = data;
        wstrb  = strb;
        wlast  = 1'b1;
        wvalid = 1'b1;

        // Wait for wready with timeout
        timeout_cnt = 0;
        while (!wready) begin
            @(posedge clk);
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > 1000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for wready"); end
            end
        end
        wvalid = 1'b0;
        wlast  = 1'b0;

        // Complete the Wishbone transaction
        complete_wb_transaction(inject_wb_err);

        exp_id   = id;
        exp_resp = inject_wb_err ? 2'b10 : 2'b00; // SLVERR or OKAY
    endtask

    // Task: check B channel response
    task automatic check_b_response(
        input [C_AXI_ID_WIDTH-1:0] exp_id,
        input [1:0]                exp_resp
    );
        // Wait for bvalid with timeout
        timeout_cnt = 0;
        while (!bvalid) begin
            @(posedge clk);
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > 1000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for bvalid"); end
            end
        end

        // Check ID and RESP
        if (bid !== exp_id) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BID mismatch. Expected %0d, got %0d", exp_id, bid); end
        end
        if (bresp !== exp_resp) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BRESP mismatch. Expected %0b, got %0b", exp_resp, bresp); end
        end

        // Complete handshake
        bready = 1'b1;
        @(posedge clk);
        bready = 1'b0;
    endtask

    // Test: b_handshake - basic handshake, bvalid asserted, bready completes it
    task automatic test_b_handshake();
        reg [C_AXI_ID_WIDTH-1:0] exp_id;
        reg [1:0]                exp_resp;
        $display("TEST: b_handshake");
        apply_reset();
        drive_single_write(6'h01, 28'h000_0000, 32'hDEAD_BEEF, 4'hF, 1'b0, exp_id, exp_resp);

        // Wait for bvalid with timeout
        timeout_cnt = 0;
        while (!bvalid) begin
            @(posedge clk);
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > 1000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_handshake: Timeout waiting for bvalid"); end
            end
        end

        // Check values
        if (bid !== exp_id)   begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_handshake: BID mismatch"); end
        if (bresp !== exp_resp) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_handshake: BRESP mismatch"); end

        // Handshake
        bready = 1'b1;
        @(posedge clk);
        bready = 1'b0;

        // bvalid should deassert after handshake (if no other pending)
        @(posedge clk);
        if (bvalid !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_handshake: bvalid did not deassert after handshake"); end
        $display("PASS: b_handshake");
    endtask

    // Test: b_valid_pending - bvalid remains high until bready is asserted
    task automatic test_b_valid_pending();
        reg [C_AXI_ID_WIDTH-1:0] exp_id;
        reg [1:0]                exp_resp;
        $display("TEST: b_valid_pending");
        apply_reset();
        drive_single_write(6'h02, 28'h000_0004, 32'hCAFE_F00D, 4'hF, 1'b0, exp_id, exp_resp);

        // Wait for bvalid with timeout
        timeout_cnt = 0;
        while (!bvalid) begin
            @(posedge clk);
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > 1000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_valid_pending: Timeout waiting for bvalid"); end
            end
        end

        // Keep bready low for several cycles
        repeat(5) begin
            @(posedge clk);
            if (bvalid !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_valid_pending: bvalid dropped before bready"); end
            if (bid !== exp_id)   begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_valid_pending: BID changed while pending"); end
            if (bresp !== exp_resp) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_valid_pending: BRESP changed while pending"); end
        end

        // Now complete handshake
        bready = 1'b1;
        @(posedge clk);
        bready = 1'b0;

        // bvalid should deassert after handshake
        @(posedge clk);
        if (bvalid !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_valid_pending: bvalid did not deassert after handshake"); end
        $display("PASS: b_valid_pending");
    endtask

    // Test: b_success - response code OKAY (00) on successful Wishbone transaction
    task automatic test_b_success();
        reg [C_AXI_ID_WIDTH-1:0] exp_id;
        reg [1:0]                exp_resp;
        $display("TEST: b_success");
        apply_reset();
        drive_single_write(6'h03, 28'h000_0008, 32'h1234_5678, 4'hF, 1'b0, exp_id, exp_resp);
        if (exp_resp !== 2'b00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_success: Expected OKAY response"); end
        check_b_response(exp_id, exp_resp);
        $display("PASS: b_success");
    endtask

    // Test: b_error - response code SLVERR (10) when Wishbone returns error
    task automatic test_b_error();
        reg [C_AXI_ID_WIDTH-1:0] exp_id;
        reg [1:0]                exp_resp;
        $display("TEST: b_error");
        apply_reset();
        drive_single_write(6'h04, 28'h000_000C, 32'hDEAD_0001, 4'hF, 1'b1, exp_id, exp_resp);
        if (exp_resp !== 2'b10) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_error: Expected SLVERR response"); end
        check_b_response(exp_id, exp_resp);
        $display("PASS: b_error");
    endtask

    // Test: b_id_nonzero - verify that non-zero IDs are correctly returned
    task automatic test_b_id_nonzero();
        reg [C_AXI_ID_WIDTH-1:0] exp_id;
        reg [1:0]                exp_resp;
        $display("TEST: b_id_nonzero");
        apply_reset();
        // Use max ID value
        drive_single_write({C_AXI_ID_WIDTH{1'b1}}, 28'h000_0010, 32'hAAAA_BBBB, 4'hF, 1'b0, exp_id, exp_resp);
        check_b_response(exp_id, exp_resp);
        // Use another non-zero ID
        drive_single_write(6'h2A, 28'h000_0014, 32'hCCCC_DDDD, 4'hF, 1'b0, exp_id, exp_resp);
        check_b_response(exp_id, exp_resp);
        $display("PASS: b_id_nonzero");
    endtask

    // Test: b_backpressure - multiple transactions, check FIFO behavior and backpressure
    task automatic test_b_backpressure();
        reg [C_AXI_ID_WIDTH-1:0] exp_id1, exp_id2, exp_id3;
        reg [1:0]                exp_resp1, exp_resp2, exp_resp3;
        $display("TEST: b_backpressure");
        apply_reset();

        // Send three transactions without consuming B responses
        drive_single_write(6'h10, 28'h000_0100, 32'h1111_1111, 4'hF, 1'b0, exp_id1, exp_resp1);
        drive_single_write(6'h11, 28'h000_0104, 32'h2222_2222, 4'hF, 1'b0, exp_id2, exp_resp2);
        drive_single_write(6'h12, 28'h000_0108, 32'h3333_3333, 4'hF, 1'b0, exp_id3, exp_resp3);

        // Now consume responses in order
        check_b_response(exp_id1, exp_resp1);
        check_b_response(exp_id2, exp_resp2);
        check_b_response(exp_id3, exp_resp3);

        // Verify bvalid is low after all consumed
        @(posedge clk);
        if (bvalid !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_backpressure: bvalid not low after consuming all responses"); end

        // Now test interleaved: send one, consume, send another, consume
        drive_single_write(6'h20, 28'h000_0200, 32'h4444_4444, 4'hF, 1'b0, exp_id1, exp_resp1);
        check_b_response(exp_id1, exp_resp1);
        drive_single_write(6'h21, 28'h000_0204, 32'h5555_5555, 4'hF, 1'b0, exp_id2, exp_resp2);
        check_b_response(exp_id2, exp_resp2);

        // Test with error mixed
        drive_single_write(6'h30, 28'h000_0300, 32'h6666_6666, 4'hF, 1'b0, exp_id1, exp_resp1);
        drive_single_write(6'h31, 28'h000_0304, 32'h7777_7777, 4'hF, 1'b1, exp_id2, exp_resp2); // error
        drive_single_write(6'h32, 28'h000_0308, 32'h8888_8888, 4'hF, 1'b0, exp_id3, exp_resp3);
        check_b_response(exp_id1, exp_resp1);
        check_b_response(exp_id2, exp_resp2);
        check_b_response(exp_id3, exp_resp3);

        $display("PASS: b_backpressure");
    endtask

    // Main test sequence
    initial begin
        test_b_handshake();
        test_b_valid_pending();
        test_b_success();
        test_b_error();
        test_b_id_nonzero();
        test_b_backpressure();

        $display("PASS: [REQ_AXI_B_CHANNEL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_FIFO_FULL_BACKPRESSURE =====
module tb_REQ_FIFO_FULL_BACKPRESSURE;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;
    localparam FIFO_DEPTH       = 1 << LGFIFO; // 16

    // Derived constants
    localparam C_AXI_STRB_WIDTH = C_AXI_DATA_WIDTH / 8; // 4

    // Clock and reset
    reg clk;
    reg rst_n;

    // AXI write address channel
    reg  [C_AXI_ID_WIDTH-1:0]   awid;
    reg  [C_AXI_ADDR_WIDTH-1:0] awaddr;
    reg  [7:0]                  awlen;
    reg  [2:0]                  awsize;
    reg  [1:0]                  awburst;
    reg  [0:0]                  awlock;
    reg  [3:0]                  awcache;
    reg  [2:0]                  awprot;
    reg  [3:0]                  awqos;
    reg                         awvalid;
    wire                        awready;

    // AXI write data channel
    reg  [C_AXI_DATA_WIDTH-1:0] wdata;
    reg  [C_AXI_STRB_WIDTH-1:0] wstrb;
    reg                         wlast;
    reg                         wvalid;
    wire                        wready;

    // AXI write response channel
    wire [C_AXI_ID_WIDTH-1:0]   bid;
    wire [1:0]                  bresp;
    wire                        bvalid;
    reg                         bready;

    // Wishbone interface
    wire                        wb_cyc;
    wire                        wb_stb;
    wire [AW-1:0]               wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] wb_data;
    wire [C_AXI_STRB_WIDTH-1:0] wb_sel;
    reg                         wb_ack;
    reg                         wb_stall;
    reg                         wb_err;

    // Instantiate DUT
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH  (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW              (AW),
        .LGFIFO          (LGFIFO)
    ) dut (
        .i_axi_clk     (clk),
        .i_axi_reset_n (rst_n),
        .o_axi_awready (awready),
        .i_axi_awid    (awid),
        .i_axi_awaddr  (awaddr),
        .i_axi_awlen   (awlen),
        .i_axi_awsize  (awsize),
        .i_axi_awburst (awburst),
        .i_axi_awlock  (awlock),
        .i_axi_awcache (awcache),
        .i_axi_awprot  (awprot),
        .i_axi_awqos   (awqos),
        .i_axi_awvalid (awvalid),
        .o_axi_wready  (wready),
        .i_axi_wdata   (wdata),
        .i_axi_wstrb   (wstrb),
        .i_axi_wlast   (wlast),
        .i_axi_wvalid  (wvalid),
        .o_axi_bid     (bid),
        .o_axi_bresp   (bresp),
        .o_axi_bvalid  (bvalid),
        .i_axi_bready  (bready),
        .o_wb_cyc      (wb_cyc),
        .o_wb_stb      (wb_stb),
        .o_wb_addr     (wb_addr),
        .o_wb_data     (wb_data),
        .o_wb_sel      (wb_sel),
        .i_wb_ack      (wb_ack),
        .i_wb_stall    (wb_stall),
        .i_wb_err      (wb_err)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task: apply reset
    task automatic apply_reset();
        clk     = 0;
        rst_n   = 0;
        awid    = '0;
        awaddr  = '0;
        awlen   = '0;
        awsize  = '0;
        awburst = '0;
        awlock  = '0;
        awcache = '0;
        awprot  = '0;
        awqos   = '0;
        awvalid = 1'b0;
        wdata   = '0;
        wstrb   = '0;
        wlast   = 1'b0;
        wvalid  = 1'b0;
        bready  = 1'b0;
        wb_ack  = 1'b0;
        wb_stall= 1'b0;
        wb_err  = 1'b0;
        repeat(5) @(posedge clk);
        rst_n = 1;
        repeat(2) @(posedge clk);
    endtask

    // Task: drive a single AXI write address beat
    task automatic drive_aw_beat(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0]                  len,
        input [2:0]                  size,
        input [1:0]                  burst
    );
        awid    <= id;
        awaddr  <= addr;
        awlen   <= len;
        awsize  <= size;
        awburst <= burst;
        awlock  <= '0;
        awcache <= '0;
        awprot  <= '0;
        awqos   <= '0;
        awvalid <= 1'b1;
    endtask

    // Task: deassert address channel
    task automatic deassert_aw();
        awvalid <= 1'b0;
        awid    <= '0;
        awaddr  <= '0;
        awlen   <= '0;
        awsize  <= '0;
        awburst <= '0;
    endtask

    // Task: drive a single AXI write data beat
    task automatic drive_w_beat(
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [C_AXI_STRB_WIDTH-1:0] strb,
        input                        last
    );
        wdata  <= data;
        wstrb  <= strb;
        wlast  <= last;
        wvalid <= 1'b1;
    endtask

    // Task: deassert data channel
    task automatic deassert_w();
        wvalid <= 1'b0;
        wdata  <= '0;
        wstrb  <= '0;
        wlast  <= 1'b0;
    endtask

    // Task: send a complete AXI write transaction (address + data with wlast)
    // Returns when both address and data are accepted (handshakes complete)
    task automatic send_axi_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0]                  len,
        input [2:0]                  size,
        input [1:0]                  burst,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [C_AXI_STRB_WIDTH-1:0] strb
    );
        reg aw_done;
        reg w_done;
        aw_done = 1'b0;
        w_done  = 1'b0;

        // Drive address
        drive_aw_beat(id, addr, len, size, burst);

        // Drive data
        drive_w_beat(data, strb, 1'b1);

        // Wait for both handshakes
        while (!aw_done || !w_done) begin
            @(posedge clk);
            if (awvalid && awready) begin
                deassert_aw();
                aw_done = 1'b1;
            end
            if (wvalid && wready) begin
                deassert_w();
                w_done = 1'b1;
            end
        end
    endtask

    // Task: wait for a Wishbone transaction to appear and complete it
    task automatic complete_wb_transaction(
        input bit expect_err = 1'b0
    );
        // Wait until wb_cyc and wb_stb are asserted
        while (!(wb_cyc && wb_stb)) begin
            @(posedge clk);
        end
        // Provide ack (and optionally err) after one cycle
        @(posedge clk);
        wb_ack  <= 1'b1;
        wb_err  <= expect_err;
        wb_stall<= 1'b0;
        @(posedge clk);
        wb_ack  <= 1'b0;
        wb_err  <= 1'b0;
    endtask

    // Task: drain all pending Wishbone transactions
    task automatic drain_wb_transactions(int count);
        for (int i = 0; i < count; i++) begin
            complete_wb_transaction(1'b0);
        end
    endtask

    // Task: accept a B response
    task automatic accept_b_response();
        bready <= 1'b1;
        while (!bvalid) begin
            @(posedge clk);
        end
        @(posedge clk);
        bready <= 1'b0;
    endtask

    // Task: fill both FIFOs by sending complete transactions without draining Wishbone
    // Returns the number of transactions sent
    task automatic fill_fifos(int count);
        for (int i = 0; i < count; i++) begin
            send_axi_write(
                6'(i),
                28'(i * 4),
                8'h00,
                3'b010,
                2'b01,
                32'(i),
                4'hF
            );
        end
    endtask

    // Main test sequence
    initial begin
        apply_reset();

        // ============================================================
        // Test 1: aw_ready_when_space
        // Verify that awready is asserted when FIFO is empty (has space)
        // ============================================================
        $display("Test 1: aw_ready_when_space");
        // After reset, FIFOs should be empty, awready should be high
        @(posedge clk);
        if (awready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not asserted after reset when FIFO empty"); end
        end
        // Drive one address beat and verify handshake
        drive_aw_beat(6'h01, 28'h000_0000, 8'h00, 3'b010, 2'b01);
        @(posedge clk);
        if (awready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready deasserted with space available"); end
        end
        // Wait for handshake
        while (!(awvalid && awready)) begin
            @(posedge clk);
        end
        deassert_aw();
        @(posedge clk);
        $display("Test 1 PASSED");

        // ============================================================
        // Test 2: w_ready_when_space
        // Verify that wready is asserted when data FIFO has space
        // ============================================================
        $display("Test 2: w_ready_when_space");
        // Drive one data beat
        drive_w_beat(32'hA5A5A5A5, 4'hF, 1'b1);
        @(posedge clk);
        if (wready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted with data FIFO space available"); end
        end
        // Wait for handshake
        while (!(wvalid && wready)) begin
            @(posedge clk);
        end
        deassert_w();
        @(posedge clk);
        $display("Test 2 PASSED");

        // Drain the pending transaction to empty FIFOs
        drain_wb_transactions(1);
        accept_b_response();

        // ============================================================
        // Test 3: aw_fifo_full
        // Fill the address FIFO until full, verify awready deasserts
        // Strategy: Send complete transactions (address+data) without
        // draining Wishbone. Both FIFOs fill, but we check awready.
        // ============================================================
        $display("Test 3: aw_fifo_full");
        // Send FIFO_DEPTH complete transactions without draining Wishbone
        fill_fifos(FIFO_DEPTH);

        // Now try one more address beat; awready should be deasserted
        @(posedge clk);
        drive_aw_beat(6'hFF, 28'hFFFF_FFF, 8'h00, 3'b010, 2'b01);
        @(posedge clk);
        if (awready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not deasserted when address FIFO full"); end
        end
        deassert_aw();
        @(posedge clk);
        $display("Test 3 PASSED");

        // ============================================================
        // Test 4: w_fifo_full
        // Fill the data FIFO until full, verify wready deasserts
        // FIFOs are already full from Test 3, so wready should be deasserted
        // ============================================================
        $display("Test 4: w_fifo_full");
        // Try one more data beat; wready should be deasserted
        @(posedge clk);
        drive_w_beat(32'hDEAD_BEEF, 4'hF, 1'b1);
        @(posedge clk);
        if (wready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not deasserted when data FIFO full"); end
        end
        deassert_w();
        @(posedge clk);
        $display("Test 4 PASSED");

        // Drain all transactions
        drain_wb_transactions(FIFO_DEPTH);
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            accept_b_response();
        end

        // ============================================================
        // Test 5: Backpressure interaction - awready and wready
        // Verify that when one FIFO is full, the corresponding ready
        // is deasserted, but the other may still accept if space exists.
        // Strategy: Fill address FIFO partially by sending transactions
        // without draining, then check wready still works.
        // Then drain some address entries (via Wishbone) to create
        // space in address FIFO while data FIFO remains full.
        // ============================================================
        $display("Test 5: Backpressure interaction");

        // Fill half the FIFOs with complete transactions
        fill_fifos(FIFO_DEPTH/2);

        // wready should still be asserted (data FIFO has space for more)
        @(posedge clk);
        if (wready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready deasserted when data FIFO has space"); end
        end

        // Now fill the remaining half to make both FIFOs full
        fill_fifos(FIFO_DEPTH/2);

        // Both should be deasserted
        @(posedge clk);
        if (awready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not deasserted when address FIFO full"); end
        end
        if (wready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not deasserted when data FIFO full"); end
        end

        // Drain one Wishbone transaction to free one slot in both FIFOs
        complete_wb_transaction(1'b0);
        accept_b_response();

        // Now both awready and wready should be asserted (one slot free)
        @(posedge clk);
        if (awready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not asserted after drain when space available"); end
        end
        if (wready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not asserted after drain when space available"); end
        end

        $display("Test 5 PASSED");

        // Drain remaining transactions
        drain_wb_transactions(FIFO_DEPTH-1);
        for (int i = 0; i < FIFO_DEPTH-1; i++) begin
            accept_b_response();
        end

        // ============================================================
        // Test 6: Verify awready/wready re-assert after complete drain
        // ============================================================
        $display("Test 6: Ready re-assert after complete drain");

        // Fill both FIFOs completely
        fill_fifos(FIFO_DEPTH);

        // Verify both are deasserted
        @(posedge clk);
        if (awready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not deasserted when full"); end
        end
        if (wready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not deasserted when full"); end
        end

        // Drain all transactions
        drain_wb_transactions(FIFO_DEPTH);
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            accept_b_response();
        end

        // After complete drain, both should be asserted
        @(posedge clk);
        if (awready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] awready not asserted after complete drain"); end
        end
        if (wready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not asserted after complete drain"); end
        end

        $display("Test 6 PASSED");

        // ============================================================
        // Test 7: Burst transaction - multiple data beats per address
        // Verify wready backpressure during burst when data FIFO fills
        // ============================================================
        $display("Test 7: Burst data FIFO backpressure");

        // Send a burst transaction with FIFO_DEPTH+2 data beats
        // Address FIFO has one entry, data FIFO will fill
        @(posedge clk);
        drive_aw_beat(6'h10, 28'h1000_0000, 8'(FIFO_DEPTH+1), 3'b010, 2'b01);
        @(posedge clk);
        // Wait for address handshake
        while (!(awvalid && awready)) begin
            @(posedge clk);
        end
        deassert_aw();

        // Send data beats until wready deasserts
        for (int i = 0; i < FIFO_DEPTH+2; i++) begin
            bit last_flag;
            last_flag = (i == FIFO_DEPTH+1) ? 1'b1 : 1'b0;
            @(posedge clk);
            drive_w_beat(32'(i * 4), 4'hF, last_flag);
            @(posedge clk);
            // Wait for handshake or observe deassertion
            if (i >= FIFO_DEPTH) begin
                // After filling data FIFO, wready should be deasserted
                if (wready !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_FULL_BACKPRESSURE] wready not deasserted during burst when data FIFO full"); end
                end
                // Deassert wvalid since it won't be accepted
                deassert_w();
                // Drain one Wishbone transaction to free space
                complete_wb_transaction(1'b0);
                accept_b_response();
                // Retry the data beat
                @(posedge clk);
                drive_w_beat(32'(i * 4), 4'hF, last_flag);
                @(posedge clk);
            end
            // Wait for handshake
            while (!(wvalid && wready)) begin
                @(posedge clk);
            end
            deassert_w();
        end

        // Drain remaining Wishbone transactions
        drain_wb_transactions(FIFO_DEPTH);
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            accept_b_response();
        end

        $display("Test 7 PASSED");

        // ============================================================
        // All tests passed
        // ============================================================
        $display("PASS: [REQ_FIFO_FULL_BACKPRESSURE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module aximwr2wbsp_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_AXI_W_CHANNEL u_REQ_AXI_W_CHANNEL();
    tb_REQ_WB_TRANSACTION_PROGRESS u_REQ_WB_TRANSACTION_PROGRESS();
    tb_REQ_WB_ERROR_HANDLING u_REQ_WB_ERROR_HANDLING();
    tb_REQ_AXI_B_CHANNEL u_REQ_AXI_B_CHANNEL();
    tb_REQ_FIFO_FULL_BACKPRESSURE u_REQ_FIFO_FULL_BACKPRESSURE();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_AXI_W_CHANNEL.__req_done && u_REQ_WB_TRANSACTION_PROGRESS.__req_done && u_REQ_WB_ERROR_HANDLING.__req_done && u_REQ_AXI_B_CHANNEL.__req_done && u_REQ_FIFO_FULL_BACKPRESSURE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
