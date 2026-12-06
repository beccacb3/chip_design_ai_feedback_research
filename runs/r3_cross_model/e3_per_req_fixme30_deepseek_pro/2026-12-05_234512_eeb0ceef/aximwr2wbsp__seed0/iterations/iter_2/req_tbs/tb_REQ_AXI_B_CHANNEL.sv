// Testbench for REQ_AXI_B_CHANNEL
// Verifies AXI write response generation for aximwr2wbsp module

`timescale 1ns / 1ps

module tb_REQ_AXI_B_CHANNEL;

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
    always #5 clk = ~clk;  // 100 MHz

    // Task: Apply reset
    task automatic apply_reset();
        rst_n <= 1'b0;
        repeat(5) @(posedge clk);
        rst_n <= 1'b1;
        repeat(2) @(posedge clk);
    endtask

    // Task: Initialize all inputs to inactive state
    task automatic init_inputs();
        awid    <= '0;
        awaddr  <= '0;
        awlen   <= '0;
        awsize  <= 3'b010;  // 4 bytes
        awburst <= 2'b01;   // INCR
        awlock  <= '0;
        awcache <= '0;
        awprot  <= '0;
        awqos   <= '0;
        awvalid <= 1'b0;
        wdata   <= '0;
        wstrb   <= '0;
        wlast   <= 1'b0;
        wvalid  <= 1'b0;
        bready  <= 1'b0;
        wb_ack  <= 1'b0;
        wb_stall<= 1'b0;
        wb_err  <= 1'b0;
    endtask

    // Task: Drive a single AXI write transaction (address + data)
    // Handles Wishbone response internally and returns after WB transaction completes
    task automatic drive_axi_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb,
        input                        expect_error  // 1 = inject WB error
    );
        reg aw_done;
        reg w_done;
        reg wb_done;
        begin
            aw_done = 1'b0;
            w_done  = 1'b0;
            wb_done = 1'b0;

            // Drive address channel
            awid    <= id;
            awaddr  <= addr;
            awlen   <= 8'd0;     // Single transfer
            awsize  <= 3'b010;   // 4 bytes
            awburst <= 2'b01;    // INCR
            awvalid <= 1'b1;

            // Drive data channel
            wdata  <= data;
            wstrb  <= strb;
            wlast  <= 1'b1;
            wvalid <= 1'b1;

            // Wait for both handshakes and Wishbone completion
            while (!aw_done || !w_done || !wb_done) begin
                @(posedge clk);

                // Address handshake: deassert awvalid on the cycle awready is high
                if (!aw_done && awready && awvalid) begin
                    awvalid <= 1'b0;
                    aw_done = 1'b1;
                end

                // Data handshake: deassert wvalid/wlast on the cycle wready is high
                if (!w_done && wready && wvalid) begin
                    wvalid <= 1'b0;
                    wlast  <= 1'b0;
                    w_done = 1'b1;
                end

                // Wishbone transaction: wait for wb_cyc && wb_stb, then respond
                if (!wb_done && wb_cyc && wb_stb) begin
                    if (expect_error) begin
                        wb_err <= 1'b1;
                        wb_ack <= 1'b0;
                    end else begin
                        wb_err <= 1'b0;
                        wb_ack <= 1'b1;
                    end
                    wb_done = 1'b1;
                end

                // Deassert Wishbone response after one cycle
                if (wb_done && (wb_ack || wb_err)) begin
                    wb_ack <= 1'b0;
                    wb_err <= 1'b0;
                end
            end

            // Ensure Wishbone signals are fully deasserted
            wb_ack <= 1'b0;
            wb_err <= 1'b0;
        end
    endtask

    // Task: Check and consume a B-channel response
    task automatic check_b_response(
        input [C_AXI_ID_WIDTH-1:0] exp_id,
        input [1:0]                exp_resp,
        input                      backpressure  // 1 = delay bready
    );
        integer wait_count;
        begin
            // Wait for bvalid with timeout
            wait_count = 0;
            while (!bvalid && wait_count < 1000) begin
                @(posedge clk);
                wait_count = wait_count + 1;
            end
            if (!bvalid) begin
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for bvalid");
            end

            // Check ID and response while bvalid is asserted
            if (bid !== exp_id) begin
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BID mismatch. Expected %0d, got %0d", exp_id, bid);
            end
            if (bresp !== exp_resp) begin
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] BRESP mismatch. Expected %0d, got %0d", exp_resp, bresp);
            end

            // Apply backpressure if requested
            if (backpressure) begin
                repeat(3) @(posedge clk);  // Delay before accepting
            end

            // Accept the response
            bready <= 1'b1;
            @(posedge clk);
            bready <= 1'b0;

            // Wait for bvalid to deassert (may take a cycle)
            repeat(2) @(posedge clk);
        end
    endtask

    // Test: b_handshake - basic handshake
    task automatic test_b_handshake();
        $display("TEST: b_handshake");
        apply_reset();
        init_inputs();

        drive_axi_write(6'd1, 28'h100, 32'hDEADBEEF, 4'hF, 1'b0);
        check_b_response(6'd1, 2'b00, 1'b0);  // OKAY response, no backpressure

        $display("PASS: b_handshake");
    endtask

    // Test: b_valid_pending - bvalid remains asserted until bready
    task automatic test_b_valid_pending();
        integer i;
        $display("TEST: b_valid_pending");
        apply_reset();
        init_inputs();

        drive_axi_write(6'd2, 28'h200, 32'hCAFEBABE, 4'hF, 1'b0);

        // Wait for bvalid
        i = 0;
        while (!bvalid && i < 1000) begin
            @(posedge clk);
            i = i + 1;
        end
        if (!bvalid) begin
            $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Timeout waiting for bvalid in b_valid_pending");
        end

        // bvalid should stay high while we wait
        repeat(5) begin
            @(posedge clk);
            if (!bvalid) begin
                $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] bvalid dropped before bready");
            end
        end

        // Now accept
        bready <= 1'b1;
        @(posedge clk);
        bready <= 1'b0;

        $display("PASS: b_valid_pending");
    endtask

    // Test: b_success - successful transaction response
    task automatic test_b_success();
        $display("TEST: b_success");
        apply_reset();
        init_inputs();

        drive_axi_write(6'd3, 28'h300, 32'h12345678, 4'hF, 1'b0);
        check_b_response(6'd3, 2'b00, 1'b0);

        $display("PASS: b_success");
    endtask

    // Test: b_error - error response from Wishbone
    task automatic test_b_error();
        $display("TEST: b_error");
        apply_reset();
        init_inputs();

        drive_axi_write(6'd4, 28'h400, 32'hA5A5A5A5, 4'hF, 1'b1);  // expect WB error
        check_b_response(6'd4, 2'b10, 1'b0);  // SLVERR response

        $display("PASS: b_error");
    endtask

    // Test: b_id_nonzero - non-zero ID
    task automatic test_b_id_nonzero();
        $display("TEST: b_id_nonzero");
        apply_reset();
        init_inputs();

        // Use maximum ID value
        drive_axi_write(6'h3F, 28'h500, 32'hFFFFFFFF, 4'hF, 1'b0);
        check_b_response(6'h3F, 2'b00, 1'b0);

        $display("PASS: b_id_nonzero");
    endtask

    // Test: b_backpressure - backpressure on bready
    task automatic test_b_backpressure();
        $display("TEST: b_backpressure");
        apply_reset();
        init_inputs();

        drive_axi_write(6'd5, 28'h600, 32'hBEEF0001, 4'hF, 1'b0);
        check_b_response(6'd5, 2'b00, 1'b1);  // with backpressure

        $display("PASS: b_backpressure");
    endtask

    // Test: Multiple transactions in sequence
    task automatic test_multiple_transactions();
        $display("TEST: multiple_transactions");
        apply_reset();
        init_inputs();

        // Send three transactions sequentially
        drive_axi_write(6'd10, 28'h1000, 32'h11111111, 4'hF, 1'b0);
        check_b_response(6'd10, 2'b00, 1'b0);

        drive_axi_write(6'd11, 28'h1004, 32'h22222222, 4'hF, 1'b0);
        check_b_response(6'd11, 2'b00, 1'b0);

        drive_axi_write(6'd12, 28'h1008, 32'h33333333, 4'hF, 1'b1);  // error
        check_b_response(6'd12, 2'b10, 1'b0);  // error response

        $display("PASS: multiple_transactions");
    endtask

    // Test: Back-to-back responses
    task automatic test_back_to_back();
        $display("TEST: back_to_back");
        apply_reset();
        init_inputs();

        // Queue up two transactions quickly
        drive_axi_write(6'd20, 28'h2000, 32'hAAAA, 4'hF, 1'b0);
        // Don't consume first response yet
        drive_axi_write(6'd21, 28'h2004, 32'hBBBB, 4'hF, 1'b0);

        // Now consume both
        check_b_response(6'd20, 2'b00, 1'b0);
        check_b_response(6'd21, 2'b00, 1'b0);

        $display("PASS: back_to_back");
    endtask

    // Test: ID preservation across multiple transactions
    task automatic test_id_preservation();
        integer i;
        $display("TEST: id_preservation");
        apply_reset();
        init_inputs();

        for (i = 0; i < 4; i = i + 1) begin
            drive_axi_write(6'(i*5 + 1), 28'(i*16 + 16'h100), 32'(i), 4'hF, 1'b0);
        end

        for (i = 0; i < 4; i = i + 1) begin
            check_b_response(6'(i*5 + 1), 2'b00, 1'b0);
        end

        $display("PASS: id_preservation");
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        rst_n = 1'b0;
        init_inputs();

        // Run all tests
        test_b_handshake();
        test_b_valid_pending();
        test_b_success();
        test_b_error();
        test_b_id_nonzero();
        test_b_backpressure();
        test_multiple_transactions();
        test_back_to_back();
        test_id_preservation();

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_AXI_B_CHANNEL]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_AXI_B_CHANNEL] Simulation timeout");
    end

endmodule
