module tb_REQ_AXI_B_CHANNEL;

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
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for wb_cyc && wb_stb");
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
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for wb_stb deassertion");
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
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for awready");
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
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for wready");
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
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for bvalid");
            end
        end

        // Check ID and RESP
        if (bid !== exp_id) begin
            $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BID mismatch. Expected %0d, got %0d", exp_id, bid);
        end
        if (bresp !== exp_resp) begin
            $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BRESP mismatch. Expected %0b, got %0b", exp_resp, bresp);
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
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_handshake: Timeout waiting for bvalid");
            end
        end

        // Check values
        if (bid !== exp_id)   $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_handshake: BID mismatch");
        if (bresp !== exp_resp) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_handshake: BRESP mismatch");

        // Handshake
        bready = 1'b1;
        @(posedge clk);
        bready = 1'b0;

        // bvalid should deassert after handshake (if no other pending)
        @(posedge clk);
        if (bvalid !== 1'b0) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_handshake: bvalid did not deassert after handshake");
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
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_valid_pending: Timeout waiting for bvalid");
            end
        end

        // Keep bready low for several cycles
        repeat(5) begin
            @(posedge clk);
            if (bvalid !== 1'b1) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_valid_pending: bvalid dropped before bready");
            if (bid !== exp_id)   $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_valid_pending: BID changed while pending");
            if (bresp !== exp_resp) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_valid_pending: BRESP changed while pending");
        end

        // Now complete handshake
        bready = 1'b1;
        @(posedge clk);
        bready = 1'b0;

        // bvalid should deassert after handshake
        @(posedge clk);
        if (bvalid !== 1'b0) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_valid_pending: bvalid did not deassert after handshake");
        $display("PASS: b_valid_pending");
    endtask

    // Test: b_success - response code OKAY (00) on successful Wishbone transaction
    task automatic test_b_success();
        reg [C_AXI_ID_WIDTH-1:0] exp_id;
        reg [1:0]                exp_resp;
        $display("TEST: b_success");
        apply_reset();
        drive_single_write(6'h03, 28'h000_0008, 32'h1234_5678, 4'hF, 1'b0, exp_id, exp_resp);
        if (exp_resp !== 2'b00) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_success: Expected OKAY response");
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
        if (exp_resp !== 2'b10) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_error: Expected SLVERR response");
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
        if (bvalid !== 1'b0) $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] b_backpressure: bvalid not low after consuming all responses");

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
        $finish;
    end

endmodule
