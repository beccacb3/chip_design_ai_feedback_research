// Testbench for REQ_AXI_W_CHANNEL
// Verifies AXI write data channel handshake, data capture, FIFO behavior, and backpressure
module tb_REQ_AXI_W_CHANNEL;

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
    task automatic apply_reset();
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
        i_axi_wdata <= data;
        i_axi_wstrb <= strb;
        i_axi_wlast <= last;
        i_axi_wvalid <= 1'b1;
        handshake_ok = 1'b0;
        timeout = 0;
        // Wait for handshake or timeout
        while (timeout < 100) begin
            @(posedge clk);
            if (o_axi_wready && i_axi_wvalid) begin
                handshake_ok = 1'b1;
                break;
            end
            timeout++;
        end
        i_axi_wvalid <= 1'b0;
        if (check_handshake && !handshake_ok) begin
            $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_handshake did not occur within timeout");
        end
    endtask

    // Task: wait for wready to be asserted
    task automatic wait_wready();
        integer timeout;
        timeout = 0;
        while (!o_axi_wready && timeout < 200) begin
            @(posedge clk);
            timeout++;
        end
        if (timeout >= 200) begin
            $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] Timeout waiting for o_axi_wready");
        end
    endtask

    // Task: drain Wishbone side to make room in FIFOs
    // Accepts a Wishbone transaction by asserting ack
    task automatic drain_wb_beat();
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
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_handshake failed");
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

            // First, we need to set up an address transaction so the DUT
            // can process the data. Without an address, the data might
            // not be forwarded to Wishbone.
            // Drive an AXI write address
            i_axi_awid    <= 6'h01;
            i_axi_awaddr  <= 28'h0001000;
            i_axi_awlen   <= 8'h00;  // single beat
            i_axi_awsize  <= 3'b010; // 4 bytes
            i_axi_awburst <= 2'b01;  // INCR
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

            // Now drive data
            wait_wready();
            drive_w_beat(expected_data, expected_strb, 1'b1, 1'b1, handshake_ok);
            if (!handshake_ok) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_nonzero handshake failed");
            end

            // Wait for Wishbone transaction and check data
            while (!(o_wb_cyc && o_wb_stb)) begin
                @(posedge clk);
            end
            // Check data and strobes on Wishbone side
            if (o_wb_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_nonzero: expected wb_data=0x%08h, got 0x%08h",
                       expected_data, o_wb_data);
            end
            if (o_wb_sel !== expected_strb) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_nonzero: expected wb_sel=0x%h, got 0x%h",
                       expected_strb, o_wb_sel);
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
            i_axi_awid    <= 6'h02;
            i_axi_awaddr  <= 28'h0002000;
            i_axi_awlen   <= 8'h00;
            i_axi_awsize  <= 3'b010;
            i_axi_awburst <= 2'b01;
            i_axi_awlock  <= 1'b0;
            i_axi_awcache <= 4'h0;
            i_axi_awprot  <= 3'h0;
            i_axi_awqos   <= 4'h0;
            i_axi_awvalid <= 1'b1;

            while (!(o_axi_awready && i_axi_awvalid)) begin
                @(posedge clk);
            end
            @(posedge clk);
            i_axi_awvalid <= 1'b0;

            wait_wready();
            drive_w_beat(expected_data, expected_strb, 1'b1, 1'b1, handshake_ok);
            if (!handshake_ok) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_zero handshake failed");
            end

            while (!(o_wb_cyc && o_wb_stb)) begin
                @(posedge clk);
            end
            if (o_wb_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_zero: expected wb_data=0x%08h, got 0x%08h",
                       expected_data, o_wb_data);
            end
            if (o_wb_sel !== expected_strb) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_data_zero: expected wb_sel=0x%h, got 0x%h",
                       expected_strb, o_wb_sel);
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
            // Fill the FIFO by sending multiple data beats without draining Wishbone
            // First, send an address with a burst length that fills the FIFO
            i_axi_awid    <= 6'h03;
            i_axi_awaddr  <= 28'h0003000;
            i_axi_awlen   <= 8'h0F;  // 16 beats (FIFO depth)
            i_axi_awsize  <= 3'b010;
            i_axi_awburst <= 2'b01;
            i_axi_awlock  <= 1'b0;
            i_axi_awcache <= 4'h0;
            i_axi_awprot  <= 3'h0;
            i_axi_awqos   <= 4'h0;
            i_axi_awvalid <= 1'b1;

            while (!(o_axi_awready && i_axi_awvalid)) begin
                @(posedge clk);
            end
            @(posedge clk);
            i_axi_awvalid <= 1'b0;

            // Send data beats until FIFO is full
            // The FIFO depth is 16. We'll try to send 20 beats.
            // After FIFO is full, wready should deassert.
            for (i = 0; i < 20; i++) begin
                wait_wready();  // This will timeout if wready never comes back
                drive_w_beat(32'h1000 + i, 4'hF, (i == 19), 1'b1, handshake_ok);
                if (!handshake_ok) begin
                    $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_fifo_not_full: handshake failed on beat %0d", i);
                end
                // After FIFO_DEPTH beats, wready should go low if we don't drain
                if (i >= FIFO_DEPTH - 1) begin
                    // Check that wready is low (FIFO full)
                    @(posedge clk);
                    if (o_axi_wready) begin
                        $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_fifo_not_full: wready should be low when FIFO full (beat %0d)", i);
                    end
                    // Drain one beat to make room
                    drain_wb_beat();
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
            i_axi_awid    <= 6'h04;
            i_axi_awaddr  <= 28'h0004000;
            i_axi_awlen   <= 8'h0F;  // 16 beats
            i_axi_awsize  <= 3'b010;
            i_axi_awburst <= 2'b01;
            i_axi_awlock  <= 1'b0;
            i_axi_awcache <= 4'h0;
            i_axi_awprot  <= 3'h0;
            i_axi_awqos   <= 4'h0;
            i_axi_awvalid <= 1'b1;

            while (!(o_axi_awready && i_axi_awvalid)) begin
                @(posedge clk);
            end
            @(posedge clk);
            i_axi_awvalid <= 1'b0;

            // Send FIFO_DEPTH beats without draining
            for (i = 0; i < FIFO_DEPTH; i++) begin
                wait_wready();
                drive_w_beat(32'h2000 + i, 4'hF, (i == FIFO_DEPTH-1), 1'b1, handshake_ok);
                if (!handshake_ok) begin
                    $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure: handshake failed on beat %0d", i);
                end
            end

            // Now wready should be low (FIFO full)
            @(posedge clk);
            if (o_axi_wready) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure: wready should be low when FIFO full");
            end

            // Attempt to drive another beat - should not be accepted
            i_axi_wdata  <= 32'hBADF00D;
            i_axi_wstrb  <= 4'hF;
            i_axi_wlast  <= 1'b1;
            i_axi_wvalid <= 1'b1;
            @(posedge clk);
            // Check that no handshake occurred (wready low)
            if (o_axi_wready && i_axi_wvalid) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure: handshake occurred when FIFO should be full");
            end
            i_axi_wvalid <= 1'b0;

            // Drain one beat and verify wready goes high again
            drain_wb_beat();
            @(posedge clk);
            if (!o_axi_wready) begin
                $fatal(1, "FAIL: [REQ_AXI_W_CHANNEL] w_backpressure: wready should be high after draining one beat");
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
        $finish;
    end

endmodule
