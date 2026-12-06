module tb_REQ_WB_TRANSACTION_START;

    // DUT parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    // Derived constants
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8;  // 4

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

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Expected values for checking
    reg [C_AXI_DATA_WIDTH-1:0] expected_wb_data;
    reg [DATA_BYTES-1:0]       expected_wb_sel;
    reg [(AW-1):0]             expected_wb_addr;

    // Task: apply reset
    task automatic apply_reset;
        clk   = 0;
        rst_n = 0;
        // Initialize all AXI inputs
        axi_awid    = '0;
        axi_awaddr  = '0;
        axi_awlen   = '0;
        axi_awsize  = '0;
        axi_awburst = '0;
        axi_awlock  = '0;
        axi_awcache = '0;
        axi_awprot  = '0;
        axi_awqos   = '0;
        axi_awvalid = 1'b0;
        axi_wdata   = '0;
        axi_wstrb   = '0;
        axi_wlast   = 1'b0;
        axi_wvalid  = 1'b0;
        axi_bready  = 1'b0;
        wb_ack      = 1'b0;
        wb_stall    = 1'b0;
        wb_err      = 1'b0;
        expected_wb_data = '0;
        expected_wb_sel  = '0;
        expected_wb_addr = '0;
        repeat(5) @(posedge clk);
        rst_n = 1;
        repeat(2) @(posedge clk);
    endtask

    // Task: send one AXI write transaction (address + single data beat)
    // Returns after both address and data are accepted.
    task automatic send_axi_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0]                  len,
        input [2:0]                  size,
        input [1:0]                  burst,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb
    );
        // Drive address channel
        axi_awid    = id;
        axi_awaddr  = addr;
        axi_awlen   = len;
        axi_awsize  = size;
        axi_awburst = burst;
        axi_awlock  = 1'b0;
        axi_awcache = 4'h0;
        axi_awprot  = 3'h0;
        axi_awqos   = 4'h0;
        axi_awvalid = 1'b1;

        // Drive data channel
        axi_wdata   = data;
        axi_wstrb   = strb;
        axi_wlast   = 1'b1;  // single beat
        axi_wvalid  = 1'b1;

        // Wait for both handshakes
        while (!(axi_awready && axi_awvalid) || !(axi_wready && axi_wvalid)) begin
            @(posedge clk);
        end
        @(posedge clk);

        // Deassert
        axi_awvalid = 1'b0;
        axi_wvalid  = 1'b0;
        axi_awid    = '0;
        axi_awaddr  = '0;
        axi_awlen   = '0;
        axi_awsize  = '0;
        axi_awburst = '0;
        axi_wdata   = '0;
        axi_wstrb   = '0;
        axi_wlast   = 1'b0;
    endtask

    // Task: wait for Wishbone transaction start (cyc and stb asserted)
    // Returns when cyc and stb are both high.
    task automatic wait_wb_start;
        while (!(wb_cyc && wb_stb)) begin
            @(posedge clk);
        end
    endtask

    // Task: complete a Wishbone transaction (acknowledge)
    task automatic complete_wb_transaction;
        // Assert ack for one cycle
        wb_ack = 1'b1;
        @(posedge clk);
        wb_ack = 1'b0;
    endtask

    // Task: check that Wishbone signals match expected values
    task automatic check_wb_signals(
        input [C_AXI_DATA_WIDTH-1:0] exp_data,
        input [DATA_BYTES-1:0]       exp_sel,
        input [(AW-1):0]             exp_addr
    );
        if (wb_data !== exp_data) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data mismatch: expected 0x%08h, got 0x%08h",
                   exp_data, wb_data);
        end
        if (wb_sel !== exp_sel) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel mismatch: expected 0x%h, got 0x%h",
                   exp_sel, wb_sel);
        end
        if (wb_addr !== exp_addr) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr mismatch: expected 0x%h, got 0x%h",
                   exp_addr, wb_addr);
        end
    endtask

    // Helper function: truncate a 28-bit address to AW bits (26 bits)
    function automatic [(AW-1):0] trunc_addr;
        input [C_AXI_ADDR_WIDTH-1:0] full_addr;
        reg [C_AXI_ADDR_WIDTH-1:0] tmp;
        begin
            tmp = full_addr;
            trunc_addr = tmp[AW-1:0];
        end
    endfunction

    // Main test sequence
    initial begin
        // Temporary variables for address truncation
        reg [C_AXI_ADDR_WIDTH-1:0] tmp_addr;

        apply_reset();

        // ------------------------------------------------------------
        // Scenario: wb_start_condition
        // Description: When both address and data FIFOs have entries,
        // the module must initiate a Wishbone write transaction.
        // ------------------------------------------------------------
        $display("Test: wb_start_condition");
        // Send a single write transaction
        tmp_addr = 28'h0001000;
        send_axi_write(
            .id   (6'h01),
            .addr (tmp_addr),
            .len  (8'h00),       // single beat
            .size (3'b010),      // 4 bytes
            .burst(2'b01),       // INCR
            .data (32'hDEADBEEF),
            .strb (4'b1111)
        );

        // After sending, the FIFOs should have entries.
        // Wait for Wishbone transaction to start.
        wait_wb_start();

        // Check that cyc and stb are asserted
        if (!wb_cyc) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc not asserted when FIFOs have entries");
        end
        if (!wb_stb) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb not asserted when FIFOs have entries");
        end

        // Check data, sel, addr
        expected_wb_data = 32'hDEADBEEF;
        expected_wb_sel  = 4'b1111;
        expected_wb_addr = trunc_addr(tmp_addr);
        check_wb_signals(expected_wb_data, expected_wb_sel, expected_wb_addr);

        // Complete the transaction
        complete_wb_transaction();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_cyc_asserted
        // Description: Verify that o_wb_cyc is asserted when a
        // Wishbone transaction is initiated.
        // ------------------------------------------------------------
        $display("Test: wb_cyc_asserted");
        tmp_addr = 28'h0002000;
        send_axi_write(
            .id   (6'h02),
            .addr (tmp_addr),
            .len  (8'h00),
            .size (3'b010),
            .burst(2'b01),
            .data (32'hCAFE1234),
            .strb (4'b1111)
        );

        wait_wb_start();
        if (!wb_cyc) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc not asserted during Wishbone transaction");
        end
        complete_wb_transaction();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_stb_asserted
        // Description: Verify that o_wb_stb is asserted when a
        // Wishbone transaction is initiated.
        // ------------------------------------------------------------
        $display("Test: wb_stb_asserted");
        tmp_addr = 28'h0003000;
        send_axi_write(
            .id   (6'h03),
            .addr (tmp_addr),
            .len  (8'h00),
            .size (3'b010),
            .burst(2'b01),
            .data (32'h12345678),
            .strb (4'b1111)
        );

        wait_wb_start();
        if (!wb_stb) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb not asserted during Wishbone transaction");
        end
        complete_wb_transaction();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_addr_nonzero
        // Description: Verify that o_wb_addr is non-zero when a
        // non-zero address is provided.
        // ------------------------------------------------------------
        $display("Test: wb_addr_nonzero");
        tmp_addr = 28'hA5A5A5A;
        send_axi_write(
            .id   (6'h04),
            .addr (tmp_addr),
            .len  (8'h00),
            .size (3'b010),
            .burst(2'b01),
            .data (32'hAAAABBBB),
            .strb (4'b1111)
        );

        wait_wb_start();
        if (wb_addr === {AW{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr is zero when non-zero address was sent");
        end
        // Check exact address
        expected_wb_addr = trunc_addr(tmp_addr);
        if (wb_addr !== expected_wb_addr) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr mismatch: expected 0x%h, got 0x%h",
                   expected_wb_addr, wb_addr);
        end
        complete_wb_transaction();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_data_nonzero
        // Description: Verify that o_wb_data is non-zero when non-zero
        // data is provided.
        // ------------------------------------------------------------
        $display("Test: wb_data_nonzero");
        tmp_addr = 28'h0005000;
        send_axi_write(
            .id   (6'h05),
            .addr (tmp_addr),
            .len  (8'h00),
            .size (3'b010),
            .burst(2'b01),
            .data (32'hF00DCAFE),
            .strb (4'b1111)
        );

        wait_wb_start();
        if (wb_data === {C_AXI_DATA_WIDTH{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data is zero when non-zero data was sent");
        end
        expected_wb_data = 32'hF00DCAFE;
        if (wb_data !== expected_wb_data) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data mismatch: expected 0x%h, got 0x%h",
                   expected_wb_data, wb_data);
        end
        complete_wb_transaction();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Additional corner case: wb_sel_nonzero
        // Verify that byte selects are correctly passed through.
        // ------------------------------------------------------------
        $display("Test: wb_sel_nonzero");
        tmp_addr = 28'h0006000;
        send_axi_write(
            .id   (6'h06),
            .addr (tmp_addr),
            .len  (8'h00),
            .size (3'b010),
            .burst(2'b01),
            .data (32'h11223344),
            .strb (4'b1010)   // only bytes 1 and 3 valid
        );

        wait_wb_start();
        expected_wb_sel = 4'b1010;
        if (wb_sel !== expected_wb_sel) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel mismatch: expected 0x%h, got 0x%h",
                   expected_wb_sel, wb_sel);
        end
        complete_wb_transaction();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Additional corner case: back-to-back transactions
        // Verify that the module can handle multiple transactions
        // sequentially.
        // ------------------------------------------------------------
        $display("Test: back_to_back_transactions");
        // Send first transaction
        tmp_addr = 28'h0007000;
        send_axi_write(
            .id   (6'h07),
            .addr (tmp_addr),
            .len  (8'h00),
            .size (3'b010),
            .burst(2'b01),
            .data (32'hAAAAAAAA),
            .strb (4'b1111)
        );
        wait_wb_start();
        expected_wb_data = 32'hAAAAAAAA;
        expected_wb_sel  = 4'b1111;
        expected_wb_addr = trunc_addr(tmp_addr);
        check_wb_signals(expected_wb_data, expected_wb_sel, expected_wb_addr);
        complete_wb_transaction();

        // Send second transaction immediately
        tmp_addr = 28'h0008000;
        send_axi_write(
            .id   (6'h08),
            .addr (tmp_addr),
            .len  (8'h00),
            .size (3'b010),
            .burst(2'b01),
            .data (32'hBBBBBBBB),
            .strb (4'b1100)
        );
        wait_wb_start();
        expected_wb_data = 32'hBBBBBBBB;
        expected_wb_sel  = 4'b1100;
        expected_wb_addr = trunc_addr(tmp_addr);
        check_wb_signals(expected_wb_data, expected_wb_sel, expected_wb_addr);
        complete_wb_transaction();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Additional corner case: stall during transaction start
        // Verify that cyc and stb remain asserted when wb_stall is
        // asserted.
        // ------------------------------------------------------------
        $display("Test: stall_during_transaction");
        tmp_addr = 28'h0009000;
        send_axi_write(
            .id   (6'h09),
            .addr (tmp_addr),
            .len  (8'h00),
            .size (3'b010),
            .burst(2'b01),
            .data (32'hCCCCCCCC),
            .strb (4'b1111)
        );

        wait_wb_start();
        // Assert stall
        wb_stall = 1'b1;
        @(posedge clk);
        // cyc and stb should remain asserted
        if (!wb_cyc) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc deasserted during stall");
        end
        if (!wb_stb) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb deasserted during stall");
        end
        // Release stall and complete
        wb_stall = 1'b0;
        complete_wb_transaction();
        $display("  PASSED");

        // ------------------------------------------------------------
        // Additional corner case: error response
        // Verify that error on Wishbone does not prevent transaction
        // start for subsequent transactions.
        // ------------------------------------------------------------
        $display("Test: error_response");
        tmp_addr = 28'h000A000;
        send_axi_write(
            .id   (6'h0A),
            .addr (tmp_addr),
            .len  (8'h00),
            .size (3'b010),
            .burst(2'b01),
            .data (32'hDDDDDDDD),
            .strb (4'b1111)
        );

        wait_wb_start();
        // Assert error
        wb_err = 1'b1;
        wb_ack = 1'b1;
        @(posedge clk);
        wb_err = 1'b0;
        wb_ack = 1'b0;

        // Send another transaction and verify it starts correctly
        tmp_addr = 28'h000B000;
        send_axi_write(
            .id   (6'h0B),
            .addr (tmp_addr),
            .len  (8'h00),
            .size (3'b010),
            .burst(2'b01),
            .data (32'hEEEEEEEE),
            .strb (4'b1111)
        );

        wait_wb_start();
        expected_wb_data = 32'hEEEEEEEE;
        expected_wb_sel  = 4'b1111;
        expected_wb_addr = trunc_addr(tmp_addr);
        check_wb_signals(expected_wb_data, expected_wb_sel, expected_wb_addr);
        complete_wb_transaction();
        $display("  PASSED");

        // All tests passed
        $display("PASS: [REQ_WB_TRANSACTION_START]");
        $finish;
    end

endmodule
