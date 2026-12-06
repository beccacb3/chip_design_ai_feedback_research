module tb_REQ_AUTO_RELOAD_CONFIG;

    // Parameters
    localparam BW = 32;
    localparam VW = BW - 1;

    // DUT Signals
    reg i_clk;
    reg i_rst;
    reg i_ce;
    reg i_wb_cyc;
    reg i_wb_stb;
    reg i_wb_we;
    reg [BW-1:0] i_wb_data;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;

    // DUT Instance
    ziptimer #(.BW(BW), .RELOADABLE(1)) dut (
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

    // Clock Generation
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk; // 10 time units clock period
    end

    // Test Procedure
    initial begin
        // Initialize signals
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Reset DUT
        #10;
        i_rst = 0;
        #10;

        // Test Case 1: Enable auto-reload with non-zero value
        reload_enabled_write(32'h0000000A); // Write 10 with auto-reload enabled
        #10; // Wait for a clock cycle
        check_auto_reload(32'h0000000A); // Check if auto-reload is set correctly

        // Test Case 2: Disable auto-reload
        reload_disabled_write(); // Write 0 to disable auto-reload
        #10; // Wait for a clock cycle
        check_auto_reload(32'h00000000); // Check if auto-reload is disabled

        // End of tests
        $display("PASS: [REQ_AUTO_RELOAD_CONFIG]");
        $finish;
    end

    // Task to write a value and enable auto-reload
    task reload_enabled_write(input logic [BW-1:0] value);
        begin
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {1'b1, value[BW-2:0]}; // Set MSB to enable auto-reload
            #10; // Wait for a clock cycle
            i_wb_stb = 0;
            #10; // Wait for acknowledgment
            i_wb_cyc = 0;
            #20; // Additional wait for acknowledgment
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Acknowledgment not received for reload_enabled_write");
            end
        end
    endtask

    // Task to write a value and disable auto-reload
    task reload_disabled_write();
        begin
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'h00000000; // Write 0 to disable auto-reload
            #10; // Wait for a clock cycle
            i_wb_stb = 0;
            #10; // Wait for acknowledgment
            i_wb_cyc = 0;
            #20; // Additional wait for acknowledgment
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Acknowledgment not received for reload_disabled_write");
            end
        end
    endtask

    // Task to check the auto-reload status
    task check_auto_reload(input logic [BW-1:0] expected_value);
        begin
            // Wait for the timer to settle
            #10;
            if (o_wb_data != expected_value) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Expected auto-reload value %h, got %h", expected_value, o_wb_data);
            end
        end
    endtask

endmodule
