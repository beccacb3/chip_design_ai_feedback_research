module tb_REQ_WB_STALL;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // Testbench signals
    logic i_clk;
    logic i_rst;
    logic i_ce;
    logic i_wb_cyc;
    logic i_wb_stb;
    logic i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;

    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(RELOADABLE)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );

    // Clock generation
    always #5 i_clk = ~i_clk;

    // Timeout counter for Wishbone operations
    localparam WB_TIMEOUT = 1000;

    // Task to check o_wb_stall is deasserted
    task automatic check_stall_deasserted();
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall is asserted (expected 0)");
        end
    endtask

    // Task to perform a Wishbone write
    task automatic wb_write(input logic [BW-1:0] data);
        integer timeout;
        // Drive write request at negedge to avoid races
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        // Wait for ack with timeout
        timeout = 0;
        while (!o_wb_ack && timeout < WB_TIMEOUT) begin
            @(negedge i_clk);
            check_stall_deasserted();
            timeout = timeout + 1;
        end
        if (timeout >= WB_TIMEOUT) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] Timeout waiting for o_wb_ack during write");
        end
        // Deassert control signals after ack is seen
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        check_stall_deasserted();
    endtask

    // Task to perform a Wishbone read
    task automatic wb_read(output logic [BW-1:0] data);
        integer timeout;
        // Drive read request at negedge to avoid races
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        // Wait for ack with timeout
        timeout = 0;
        while (!o_wb_ack && timeout < WB_TIMEOUT) begin
            @(negedge i_clk);
            check_stall_deasserted();
            timeout = timeout + 1;
        end
        if (timeout >= WB_TIMEOUT) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] Timeout waiting for o_wb_ack during read");
        end
        data = o_wb_data;
        // Deassert control signals after ack is seen
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
        check_stall_deasserted();
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b1;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we = 1'b0;
        i_wb_data = '0;

        // Apply reset and hold for several cycles
        repeat(5) @(negedge i_clk);
        i_rst = 1'b0;
        repeat(2) @(negedge i_clk);

        // Check o_wb_stall is deasserted after reset
        check_stall_deasserted();

        // Enable clock enable for timer operation
        i_ce = 1'b1;

        // Test 1: Check o_wb_stall during idle (no bus cycle)
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        repeat(5) @(negedge i_clk);
        check_stall_deasserted();

        // Test 2: Check o_wb_stall during a write cycle
        wb_write(32'h0000_0010);

        // Test 3: Check o_wb_stall during a read cycle
        begin
            logic [BW-1:0] read_data;
            wb_read(read_data);
        end

        // Test 4: Check o_wb_stall during timer countdown (no bus activity)
        wb_write(32'h0000_0005);
        repeat(10) @(negedge i_clk);
        check_stall_deasserted();

        // Test 5: Check o_wb_stall when timer reaches zero and interrupt fires
        begin
            integer timeout;
            timeout = 0;
            while (!o_int && timeout < WB_TIMEOUT) begin
                @(negedge i_clk);
                check_stall_deasserted();
                timeout = timeout + 1;
            end
            if (timeout >= WB_TIMEOUT) begin
                $fatal(1, "FAIL: [REQ_WB_STALL] Timeout waiting for o_int");
            end
        end
        repeat(5) @(negedge i_clk);
        check_stall_deasserted();

        // Test 6: Check o_wb_stall during back-to-back bus cycles
        wb_write(32'h0000_000A);
        begin
            logic [BW-1:0] read_data;
            wb_read(read_data);
        end

        // Test 7: Check o_wb_stall with auto-reload enabled
        wb_write({1'b1, 31'h0000_0003});
        repeat(20) @(negedge i_clk);
        check_stall_deasserted();

        // Test 8: Check o_wb_stall during reset
        i_rst = 1'b1;
        repeat(3) @(negedge i_clk);
        check_stall_deasserted();
        i_rst = 1'b0;
        repeat(2) @(negedge i_clk);
        check_stall_deasserted();

        // Test 9: Check o_wb_stall with clock enable deasserted
        i_ce = 1'b0;
        wb_write(32'h0000_000F);
        repeat(10) @(negedge i_clk);
        check_stall_deasserted();

        // Test 10: Check o_wb_stall during partial bus cycle (cyc without stb)
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        repeat(5) @(negedge i_clk);
        check_stall_deasserted();
        i_wb_cyc = 1'b0;
        @(negedge i_clk);
        check_stall_deasserted();

        // Test 11: Check o_wb_stall during stb without cyc
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        repeat(5) @(negedge i_clk);
        check_stall_deasserted();
        i_wb_stb = 1'b0;
        @(negedge i_clk);
        check_stall_deasserted();

        // Test 12: Check o_wb_stall with both cyc and stb but no we (read-like)
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        begin
            integer timeout;
            timeout = 0;
            while (!o_wb_ack && timeout < WB_TIMEOUT) begin
                @(negedge i_clk);
                check_stall_deasserted();
                timeout = timeout + 1;
            end
            if (timeout >= WB_TIMEOUT) begin
                $fatal(1, "FAIL: [REQ_WB_STALL] Timeout waiting for o_wb_ack in test 12");
            end
        end
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
        check_stall_deasserted();

        // All checks passed
        $display("PASS: [REQ_WB_STALL]");
        $finish;
    end

endmodule
