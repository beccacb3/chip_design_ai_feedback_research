`timescale 1ns / 1ps

module tb_aximwr2wbsp;

    // DUT Parameters
    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;
    localparam FIFO_DEPTH       = 1 << LGFIFO;

    // Derived constants
    localparam DATA_BYTES = C_AXI_DATA_WIDTH / 8;

    // Clock and Reset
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

    // DUT Instantiation
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW             (AW),
        .LGFIFO         (LGFIFO)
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

    // Test control
    integer test_num;
    integer i, j, k;
    reg [C_AXI_ADDR_WIDTH-1:0] expected_addr_full;
    reg [AW-1:0]               expected_addr;
    reg [C_AXI_DATA_WIDTH-1:0] expected_data;
    reg [DATA_BYTES-1:0]       expected_sel;
    reg [C_AXI_ID_WIDTH-1:0]   expected_id;
    reg [1:0]                  expected_resp;

    // Temporary variables for part-select workaround
    reg [C_AXI_ADDR_WIDTH-1:0] tmp_addr;
    reg [C_AXI_ID_WIDTH-1:0]   tmp_id;

    // Task: Apply reset
    task automatic apply_reset;
        begin
            rst_n <= 1'b0;
            axi_awvalid <= 1'b0;
            axi_wvalid  <= 1'b0;
            axi_bready  <= 1'b0;
            wb_ack      <= 1'b0;
            wb_stall    <= 1'b0;
            wb_err      <= 1'b0;
            repeat(5) @(posedge clk);
            rst_n <= 1'b1;
            repeat(2) @(posedge clk);
        end
    endtask

    // Task: Wait for Wishbone transaction and check
    // Samples wb_* signals one cycle after wb_cyc && wb_stb to avoid races
    task automatic check_wb_transaction(
        input [AW-1:0]               exp_addr,
        input [C_AXI_DATA_WIDTH-1:0] exp_data,
        input [DATA_BYTES-1:0]       exp_sel,
        input                        expect_err,
        input                        inject_stall
    );
        reg [AW-1:0]               captured_addr;
        reg [C_AXI_DATA_WIDTH-1:0] captured_data;
        reg [DATA_BYTES-1:0]       captured_sel;
        begin
            // Wait for wb_cyc and wb_stb to be asserted
            while (!(wb_cyc && wb_stb)) @(posedge clk);

            // Wait one full cycle to let combinational outputs settle
            @(posedge clk);

            // Capture values after they have stabilized
            captured_addr = wb_addr;
            captured_data = wb_data;
            captured_sel  = wb_sel;

            // Check captured values
            if (captured_addr !== exp_addr) begin
                $fatal(1, "FAIL: WB addr mismatch. Expected %h, got %h", exp_addr, captured_addr);
            end
            if (captured_data !== exp_data) begin
                $fatal(1, "FAIL: WB data mismatch. Expected %h, got %h", exp_data, captured_data);
            end
            if (captured_sel !== exp_sel) begin
                $fatal(1, "FAIL: WB sel mismatch. Expected %h, got %h", exp_sel, captured_sel);
            end

            // Optionally inject stall before completing transaction
            if (inject_stall) begin
                wb_stall <= 1'b1;
                @(posedge clk);
                wb_stall <= 1'b0;
            end

            // Complete transaction
            if (expect_err) begin
                wb_err <= 1'b1;
                @(posedge clk);
                wb_err <= 1'b0;
                wb_ack <= 1'b0;
            end else begin
                wb_ack <= 1'b1;
                @(posedge clk);
                wb_ack <= 1'b0;
            end
        end
    endtask

    // Task: Send AXI write address
    task automatic send_axi_aw(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0]                  len,
        input [2:0]                  size,
        input [1:0]                  burst,
        input [0:0]                  lock,
        input [3:0]                  cache,
        input [2:0]                  prot,
        input [3:0]                  qos
    );
        begin
            axi_awid    <= id;
            axi_awaddr  <= addr;
            axi_awlen   <= len;
            axi_awsize  <= size;
            axi_awburst <= burst;
            axi_awlock  <= lock;
            axi_awcache <= cache;
            axi_awprot  <= prot;
            axi_awqos   <= qos;
            axi_awvalid <= 1'b1;
            @(posedge clk);
            while (!axi_awready) @(posedge clk);
            axi_awvalid <= 1'b0;
        end
    endtask

    // Task: Send AXI write data
    task automatic send_axi_w(
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb,
        input                        last
    );
        begin
            axi_wdata  <= data;
            axi_wstrb  <= strb;
            axi_wlast  <= last;
            axi_wvalid <= 1'b1;
            @(posedge clk);
            while (!axi_wready) @(posedge clk);
            axi_wvalid <= 1'b0;
        end
    endtask

    // Task: Check AXI write response
    task automatic check_axi_b(
        input [C_AXI_ID_WIDTH-1:0] exp_id,
        input [1:0]                exp_resp
    );
        begin
            axi_bready <= 1'b1;
            while (!axi_bvalid) @(posedge clk);
            if (axi_bid !== exp_id) begin
                $fatal(1, "FAIL: AXI BID mismatch. Expected %h, got %h", exp_id, axi_bid);
            end
            if (axi_bresp !== exp_resp) begin
                $fatal(1, "FAIL: AXI BRESP mismatch. Expected %h, got %h", exp_resp, axi_bresp);
            end
            @(posedge clk);
            axi_bready <= 1'b0;
        end
    endtask

    // Task: Perform a complete single write transaction
    task automatic single_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [C_AXI_DATA_WIDTH-1:0] data,
        input [DATA_BYTES-1:0]       strb,
        input                        expect_err,
        input                        inject_stall
    );
        begin
            fork
                begin
                    send_axi_aw(id, addr, 8'd0, 3'd2, 2'b01, 1'b0, 4'h0, 3'h0, 4'h0);
                end
                begin
                    send_axi_w(data, strb, 1'b1);
                end
            join

            // Compute expected values
            expected_addr_full = addr;
            expected_addr = expected_addr_full[AW-1:0];
            expected_data = data;
            expected_sel  = strb;

            // Check WB transaction
            check_wb_transaction(expected_addr, expected_data, expected_sel, expect_err, inject_stall);

            // Check AXI response
            expected_id   = id;
            expected_resp = expect_err ? 2'b10 : 2'b00;
            check_axi_b(expected_id, expected_resp);
        end
    endtask

    // Task: Perform a burst write transaction
    task automatic burst_write(
        input [C_AXI_ID_WIDTH-1:0]   id,
        input [C_AXI_ADDR_WIDTH-1:0] addr,
        input [7:0]                  len,
        input [2:0]                  size,
        input [1:0]                  burst_type,
        input [C_AXI_DATA_WIDTH-1:0] data_template,
        input [DATA_BYTES-1:0]       strb_template,
        input                        expect_err,
        input                        inject_stall
    );
        integer beat;
        reg [C_AXI_ADDR_WIDTH-1:0] current_addr;
        reg [C_AXI_DATA_WIDTH-1:0] current_data;
        reg [DATA_BYTES-1:0]       current_strb;
        begin
            current_addr = addr;
            // Send address
            send_axi_aw(id, addr, len, size, burst_type, 1'b0, 4'h0, 3'h0, 4'h0);

            // Send data beats
            for (beat = 0; beat <= len; beat = beat + 1) begin
                current_data = data_template + beat;
                current_strb = strb_template;
                send_axi_w(current_data, current_strb, (beat == len));

                // Compute expected values for this beat
                expected_addr_full = current_addr;
                expected_addr = expected_addr_full[AW-1:0];
                expected_data = current_data;
                expected_sel  = current_strb;

                // Check WB transaction for this beat
                check_wb_transaction(expected_addr, expected_data, expected_sel, expect_err, inject_stall);

                // Update expected address for next beat
                if (burst_type == 2'b01) begin // INCR
                    current_addr = current_addr + (1 << size);
                end
            end

            // Check AXI response
            expected_id   = id;
            expected_resp = expect_err ? 2'b10 : 2'b00;
            check_axi_b(expected_id, expected_resp);
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        test_num = 0;
        $display("Starting aximwr2wbsp testbench...");

        // Test 1: Reset behavior
        test_num = 1;
        $display("Test %0d: Reset behavior", test_num);
        apply_reset();
        // After reset, check that no transaction is in progress
        if (axi_bvalid  !== 1'b0) $fatal(1, "FAIL: axi_bvalid not 0 after reset");
        if (wb_cyc       !== 1'b0) $fatal(1, "FAIL: wb_cyc not 0 after reset");
        if (wb_stb       !== 1'b0) $fatal(1, "FAIL: wb_stb not 0 after reset");

        // Test 2: Simple single write, no error, no stall
        test_num = 2;
        $display("Test %0d: Simple single write", test_num);
        apply_reset();
        single_write(6'h01, 28'h00000100, 32'hDEADBEEF, 4'hF, 1'b0, 1'b0);

        // Test 3: Single write with byte strobes
        test_num = 3;
        $display("Test %0d: Single write with byte strobes", test_num);
        apply_reset();
        single_write(6'h02, 28'h00000200, 32'hCAFE1234, 4'h3, 1'b0, 1'b0);

        // Test 4: Single write with Wishbone error
        test_num = 4;
        $display("Test %0d: Single write with WB error", test_num);
        apply_reset();
        single_write(6'h03, 28'h00000300, 32'h5555AAAA, 4'hF, 1'b1, 1'b0);

        // Test 5: Single write with Wishbone stall
        test_num = 5;
        $display("Test %0d: Single write with WB stall", test_num);
        apply_reset();
        single_write(6'h04, 28'h00000400, 32'h12345678, 4'hF, 1'b0, 1'b1);

        // Test 6: Burst write, INCR, length 3
        test_num = 6;
        $display("Test %0d: Burst write INCR length 3", test_num);
        apply_reset();
        burst_write(6'h05, 28'h00001000, 8'd3, 3'd2, 2'b01, 32'hA0000000, 4'hF, 1'b0, 1'b0);

        // Test 7: Burst write with error on all beats
        test_num = 7;
        $display("Test %0d: Burst write with error", test_num);
        apply_reset();
        burst_write(6'h06, 28'h00002000, 8'd2, 3'd2, 2'b01, 32'hB0000000, 4'hF, 1'b1, 1'b0);

        // Test 8: Back-to-back single writes
        test_num = 8;
        $display("Test %0d: Back-to-back single writes", test_num);
        apply_reset();
        fork
            begin
                single_write(6'h07, 28'h00005000, 32'h11111111, 4'hF, 1'b0, 1'b0);
            end
            begin
                @(posedge clk);
                @(posedge clk);
                single_write(6'h08, 28'h00006000, 32'h22222222, 4'hF, 1'b0, 1'b0);
            end
        join

        // Test 9: FIFO full condition (fill FIFO and check backpressure)
        test_num = 9;
        $display("Test %0d: FIFO full backpressure", test_num);
        apply_reset();
        // Send multiple addresses without sending data or completing WB transactions
        for (i = 0; i < FIFO_DEPTH + 2; i = i + 1) begin
            tmp_id = i[C_AXI_ID_WIDTH-1:0];
            axi_awid    <= tmp_id;
            axi_awaddr  <= 28'h1000 + (i * 4);
            axi_awlen   <= 8'd0;
            axi_awsize  <= 3'd2;
            axi_awburst <= 2'b01;
            axi_awlock  <= 1'b0;
            axi_awcache <= 4'h0;
            axi_awprot  <= 3'h0;
            axi_awqos   <= 4'h0;
            axi_awvalid <= 1'b1;
            @(posedge clk);
            while (!axi_awready) @(posedge clk);
            axi_awvalid <= 1'b0;
        end
        // Now send data and complete WB transactions for all queued writes
        for (i = 0; i < FIFO_DEPTH + 2; i = i + 1) begin
            tmp_addr = 28'h1000 + (i * 4);
            expected_addr = tmp_addr[AW-1:0];
            expected_data = 32'h0;
            expected_sel  = 4'hF;
            tmp_id = i[C_AXI_ID_WIDTH-1:0];
            // Send data for this transaction
            send_axi_w(32'h0, 4'hF, 1'b1);
            check_wb_transaction(expected_addr, 32'h0, 4'hF, 1'b0, 1'b0);
            check_axi_b(tmp_id, 2'b00);
        end

        // Test 10: Write with all strobes zero (should still complete)
        test_num = 10;
        $display("Test %0d: Write with zero strobes", test_num);
        apply_reset();
        single_write(6'h09, 28'h00007000, 32'h0, 4'h0, 1'b0, 1'b0);

        // Test 11: Multiple burst writes interleaved
        test_num = 11;
        $display("Test %0d: Interleaved burst writes", test_num);
        apply_reset();
        fork
            begin
                burst_write(6'h0A, 28'h0000A000, 8'd1, 3'd2, 2'b01, 32'hC0000000, 4'hF, 1'b0, 1'b0);
            end
            begin
                @(posedge clk);
                @(posedge clk);
                burst_write(6'h0B, 28'h0000B000, 8'd1, 3'd2, 2'b01, 32'hD0000000, 4'hF, 1'b0, 1'b0);
            end
        join

        // Test 12: AXI response handshake (bready deasserted)
        test_num = 12;
        $display("Test %0d: AXI response handshake", test_num);
        apply_reset();
        fork
            begin
                send_axi_aw(6'h0C, 28'h0000C000, 8'd0, 3'd2, 2'b01, 1'b0, 4'h0, 3'h0, 4'h0);
                send_axi_w(32'hEEEEEEEE, 4'hF, 1'b1);
            end
            begin
                tmp_addr = 28'h0000C000;
                expected_addr = tmp_addr[AW-1:0];
                check_wb_transaction(expected_addr, 32'hEEEEEEEE, 4'hF, 1'b0, 1'b0);
            end
        join
        // Wait for bvalid, but don't assert bready immediately
        while (!axi_bvalid) @(posedge clk);
        repeat(3) @(posedge clk);
        check_axi_b(6'h0C, 2'b00);

        // Test 13: Address not aligned to size
        test_num = 13;
        $display("Test %0d: Unaligned address", test_num);
        apply_reset();
        single_write(6'h0D, 28'h00000001, 32'h12345678, 4'hF, 1'b0, 1'b0);

        // Test 14: Maximum burst length (255)
        test_num = 14;
        $display("Test %0d: Maximum burst length", test_num);
        apply_reset();
        burst_write(6'h0E, 28'h00000000, 8'd255, 3'd2, 2'b01, 32'h0, 4'hF, 1'b0, 1'b0);

        // Test 15: Concurrent address and data valid
        test_num = 15;
        $display("Test %0d: Concurrent AW and W valid", test_num);
        apply_reset();
        axi_awid    <= 6'h0F;
        axi_awaddr  <= 28'h0000F000;
        axi_awlen   <= 8'd0;
        axi_awsize  <= 3'd2;
        axi_awburst <= 2'b01;
        axi_awlock  <= 1'b0;
        axi_awcache <= 4'h0;
        axi_awprot  <= 3'h0;
        axi_awqos   <= 4'h0;
        axi_awvalid <= 1'b1;
        axi_wdata   <= 32'hFFFFFFFF;
        axi_wstrb   <= 4'hF;
        axi_wlast   <= 1'b1;
        axi_wvalid  <= 1'b1;
        @(posedge clk);
        while (!axi_awready || !axi_wready) @(posedge clk);
        axi_awvalid <= 1'b0;
        axi_wvalid  <= 1'b0;
        tmp_addr = 28'h0000F000;
        expected_addr = tmp_addr[AW-1:0];
        check_wb_transaction(expected_addr, 32'hFFFFFFFF, 4'hF, 1'b0, 1'b0);
        check_axi_b(6'h0F, 2'b00);

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
