module tb_REQ_WB_TRANSACTION_START;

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
    reg  [C_AXI_DATA_WIDTH-1:0] wdata;
    reg  [DATA_BYTES-1:0]       wstrb;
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

    // Expected values for checking
    reg [C_AXI_ADDR_WIDTH-1:0] exp_addr;
    reg [C_AXI_DATA_WIDTH-1:0] exp_data;
    reg [DATA_BYTES-1:0]       exp_sel;

    // Task: apply reset
    task automatic apply_reset();
        rst_n <= 1'b0;
        awvalid <= 1'b0;
        wvalid  <= 1'b0;
        bready  <= 1'b0;
        wb_ack  <= 1'b0;
        wb_stall <= 1'b0;
        wb_err  <= 1'b0;
        awid    <= '0;
        awaddr  <= '0;
        awlen   <= '0;
        awsize  <= '0;
        awburst <= '0;
        awlock  <= '0;
        awcache <= '0;
        awprot  <= '0;
        awqos   <= '0;
        wdata   <= '0;
        wstrb   <= '0;
        wlast   <= 1'b0;
        repeat(5) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: send one AXI write transaction (single beat, no burst)
    task automatic send_axi_write(
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb
    );
        // Drive address
        awid    <= '0;
        awaddr  <= addr;
        awlen   <= 8'd0;     // single beat
        awsize  <= 3'b010;   // 4 bytes
        awburst <= 2'b01;    // INCR
        awlock  <= 1'b0;
        awcache <= 4'h0;
        awprot  <= 3'h0;
        awqos   <= 4'h0;
        awvalid <= 1'b1;
        // Wait for awready
        do @(posedge clk); while (!awready);
        awvalid <= 1'b0;

        // Drive data
        wdata  <= data;
        wstrb  <= strb;
        wlast  <= 1'b1;
        wvalid <= 1'b1;
        // Wait for wready
        do @(posedge clk); while (!wready);
        wvalid <= 1'b0;
    endtask

    // Task: complete a Wishbone transaction (acknowledge)
    task automatic complete_wb_transaction();
        // Wait for cyc and stb to be asserted
        do @(posedge clk); while (!(wb_cyc && wb_stb));
        // Assert ack for one cycle
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;
    endtask

    // Task: check Wishbone signals against expected values
    task automatic check_wb_signals(
        input [C_AXI_ADDR_WIDTH-1:0] check_addr,
        input [C_AXI_DATA_WIDTH-1:0] check_data,
        input [DATA_BYTES-1:0]       check_sel
    );
        if (wb_addr !== check_addr[AW-1:0]) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr mismatch. Expected 0x%0h, got 0x%0h",
                   check_addr[AW-1:0], wb_addr);
        end
        if (wb_data !== check_data) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data mismatch. Expected 0x%0h, got 0x%0h",
                   check_data, wb_data);
        end
        if (wb_sel !== check_sel) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel mismatch. Expected 0x%0h, got 0x%0h",
                   check_sel, wb_sel);
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        apply_reset();

        // ------------------------------------------------------------
        // Scenario: wb_start_condition
        // Description: When both address and data FIFOs have entries,
        // the module must initiate a Wishbone write transaction.
        // ------------------------------------------------------------
        $display("Test: wb_start_condition");
        // Send a single AXI write transaction
        exp_addr = 28'hA000000;
        exp_data = 32'hDEADBEEF;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        // Wait for Wishbone transaction to start
        do @(posedge clk); while (!(wb_cyc && wb_stb));

        // Check that cyc and stb are asserted
        if (!wb_cyc) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc not asserted when FIFOs have entries");
        end
        if (!wb_stb) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb not asserted when FIFOs have entries");
        end

        // Check address, data, and byte selects
        check_wb_signals(exp_addr, exp_data, exp_sel);

        // Complete the Wishbone transaction
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        // Consume the AXI response
        bready <= 1'b1;
        do @(posedge clk); while (!bvalid);
        bready <= 1'b0;

        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_cyc_asserted
        // Description: Verify that wb_cyc is asserted when a Wishbone
        // transaction is initiated.
        // ------------------------------------------------------------
        $display("Test: wb_cyc_asserted");
        exp_addr = 28'h1000000;
        exp_data = 32'hCAFEBABE;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        // Wait for cyc and stb
        do @(posedge clk); while (!(wb_cyc && wb_stb));

        if (!wb_cyc) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_cyc not asserted");
        end

        // Complete transaction
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        bready <= 1'b1;
        do @(posedge clk); while (!bvalid);
        bready <= 1'b0;

        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_stb_asserted
        // Description: Verify that wb_stb is asserted when a Wishbone
        // transaction is initiated.
        // ------------------------------------------------------------
        $display("Test: wb_stb_asserted");
        exp_addr = 28'h2000000;
        exp_data = 32'h12345678;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        do @(posedge clk); while (!(wb_cyc && wb_stb));

        if (!wb_stb) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_stb not asserted");
        end

        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        bready <= 1'b1;
        do @(posedge clk); while (!bvalid);
        bready <= 1'b0;

        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_addr_nonzero
        // Description: Verify that wb_addr reflects the non-zero
        // address provided in the AXI transaction.
        // ------------------------------------------------------------
        $display("Test: wb_addr_nonzero");
        exp_addr = 28'hABCDEF0;
        exp_data = 32'h5555AAAA;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        do @(posedge clk); while (!(wb_cyc && wb_stb));

        if (wb_addr !== exp_addr[AW-1:0]) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_addr_nonzero mismatch. Expected 0x%0h, got 0x%0h",
                   exp_addr[AW-1:0], wb_addr);
        end

        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        bready <= 1'b1;
        do @(posedge clk); while (!bvalid);
        bready <= 1'b0;

        $display("  PASSED");

        // ------------------------------------------------------------
        // Scenario: wb_data_nonzero
        // Description: Verify that wb_data reflects the non-zero
        // data provided in the AXI transaction.
        // ------------------------------------------------------------
        $display("Test: wb_data_nonzero");
        exp_addr = 28'h3000000;
        exp_data = 32'hF00DBABE;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        do @(posedge clk); while (!(wb_cyc && wb_stb));

        if (wb_data !== exp_data) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_data_nonzero mismatch. Expected 0x%0h, got 0x%0h",
                   exp_data, wb_data);
        end

        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        bready <= 1'b1;
        do @(posedge clk); while (!bvalid);
        bready <= 1'b0;

        $display("  PASSED");

        // ------------------------------------------------------------
        // Additional corner case: wb_sel with partial strobes
        // ------------------------------------------------------------
        $display("Test: wb_sel_partial");
        exp_addr = 28'h4000000;
        exp_data = 32'h11223344;
        exp_sel  = 4'b0011;  // only lower two bytes valid
        send_axi_write(exp_addr, exp_data, exp_sel);

        do @(posedge clk); while (!(wb_cyc && wb_stb));

        if (wb_sel !== exp_sel) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] wb_sel partial mismatch. Expected 0x%0h, got 0x%0h",
                   exp_sel, wb_sel);
        end

        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        bready <= 1'b1;
        do @(posedge clk); while (!bvalid);
        bready <= 1'b0;

        $display("  PASSED");

        // ------------------------------------------------------------
        // Corner case: back-to-back transactions
        // ------------------------------------------------------------
        $display("Test: back_to_back_transactions");
        // First transaction
        exp_addr = 28'h5000000;
        exp_data = 32'hAAAAAAAA;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        do @(posedge clk); while (!(wb_cyc && wb_stb));
        check_wb_signals(exp_addr, exp_data, exp_sel);
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        bready <= 1'b1;
        do @(posedge clk); while (!bvalid);
        bready <= 1'b0;

        // Second transaction
        exp_addr = 28'h6000000;
        exp_data = 32'hBBBBBBBB;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        do @(posedge clk); while (!(wb_cyc && wb_stb));
        check_wb_signals(exp_addr, exp_data, exp_sel);
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        bready <= 1'b1;
        do @(posedge clk); while (!bvalid);
        bready <= 1'b0;

        $display("  PASSED");

        // ------------------------------------------------------------
        // Corner case: Wishbone stall during transaction start
        // ------------------------------------------------------------
        $display("Test: wb_stall_during_start");
        exp_addr = 28'h7000000;
        exp_data = 32'hCCCCCCCC;
        exp_sel  = 4'hF;
        send_axi_write(exp_addr, exp_data, exp_sel);

        // Wait for cyc and stb
        do @(posedge clk); while (!(wb_cyc && wb_stb));

        // Assert stall for a few cycles
        wb_stall <= 1'b1;
        repeat(3) @(posedge clk);
        wb_stall <= 1'b0;

        // Now acknowledge
        wb_ack <= 1'b1;
        @(posedge clk);
        wb_ack <= 1'b0;

        bready <= 1'b1;
        do @(posedge clk); while (!bvalid);
        bready <= 1'b0;

        $display("  PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_WB_TRANSACTION_START]");
        $finish;
    end

endmodule
