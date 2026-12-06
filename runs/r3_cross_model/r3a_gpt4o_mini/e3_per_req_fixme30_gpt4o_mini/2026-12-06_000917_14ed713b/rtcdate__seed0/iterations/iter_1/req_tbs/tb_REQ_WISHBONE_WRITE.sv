module tb_REQ_WISHBONE_WRITE;

    // Parameters for the DUT
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT signals
    reg i_clk;
    reg i_ppd;
    reg i_wb_cyc;
    reg i_wb_stb;
    reg i_wb_we;
    reg [31:0] i_wb_data;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [31:0] o_wb_data;

    // Instantiate the DUT
    rtcdate dut (
        .i_clk(i_clk),
        .i_ppd(i_ppd),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data)
    );

    // Clock generation
    initial begin
        i_clk = 0;
        forever #(CLK_PERIOD / 2) i_clk = ~i_clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        i_ppd = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 32'h0;

        // Wait for DUT to stabilize
        #(CLK_PERIOD * 2);

        // Run tests
        test_write_day();
        test_write_month();
        test_write_year();
        test_write_day_disabled();
        test_write_month_disabled();
        test_write_year_disabled();
        test_write_all_disabled();

        $display("PASS: [REQ_WISHBONE_WRITE]");
        $finish;
    end

    // Task to perform a Wishbone write operation
    task wb_write(input [31:0] data);
        begin
            i_wb_data = data;
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            #(CLK_PERIOD); // Wait for one clock cycle
            i_wb_stb = 0;
            #(CLK_PERIOD); // Wait for another clock cycle
            i_wb_cyc = 0;
            #(CLK_PERIOD); // Wait for another clock cycle
        end
    endtask

    // Task to check the expected output
    task check_output(input [31:0] expected);
        begin
            if (o_wb_data !== expected) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_WRITE] Expected o_wb_data = %h, got %h", expected, o_wb_data);
            end
        end
    endtask

    // Test cases
    task test_write_day();
        begin
            // Write valid day
            wb_write(32'h00000005); // Set day to 5
            check_output(32'h00000005); // Check if day is set correctly
        end
    endtask

    task test_write_month();
        begin
            // Write valid month
            wb_write(32'h0000000A); // Set month to 10 (October)
            check_output(32'h0000000A); // Check if month is set correctly
        end
    endtask

    task test_write_year();
        begin
            // Write valid year
            wb_write(32'h00000014); // Set year to 20
            check_output(32'h00000014); // Check if year is set correctly
        end
    endtask

    task test_write_day_disabled();
        begin
            // Write day disabled
            wb_write(32'hFF000000); // Disable day update
            check_output(32'h00000014); // Year should remain unchanged
        end
    endtask

    task test_write_month_disabled();
        begin
            // Write month disabled
            wb_write(32'h00FF0000); // Disable month update
            check_output(32'h00000014); // Year should remain unchanged
        end
    endtask

    task test_write_year_disabled();
        begin
            // Write year disabled
            wb_write(32'h0000FF00); // Disable year update
            check_output(32'h00000014); // Year should remain unchanged
        end
    endtask

    task test_write_all_disabled();
        begin
            // Write all disabled
            wb_write(32'hFFFFFFFF); // Disable all updates
            check_output(32'h00000014); // Year should remain unchanged
        end
    endtask

    // Task to check combined output after writing
    task check_combined_output(input [31:0] expected_day, input [31:0] expected_month, input [31:0] expected_year);
        begin
            // Combine expected values
            logic [31:0] expected = (expected_year << 16) | (expected_month << 8) | expected_day;
            check_output(expected);
        end
    endtask

    // Updated test cases with combined output checks
    task test_write_day();
        begin
            wb_write(32'h00000005); // Set day to 5
            check_combined_output(32'h00000005, 32'h00000000, 32'h00000000); // Check if day is set correctly
        end
    endtask

    task test_write_month();
        begin
            wb_write(32'h0000000A); // Set month to 10 (October)
            check_combined_output(32'h00000000, 32'h0000000A, 32'h00000000); // Check if month is set correctly
        end
    endtask

    task test_write_year();
        begin
            wb_write(32'h00000014); // Set year to 20
            check_combined_output(32'h00000000, 32'h00000000, 32'h00000014); // Check if year is set correctly
        end
    endtask

    task test_write_day_disabled();
        begin
            wb_write(32'hFF000000); // Disable day update
            check_combined_output(32'h00000000, 32'h00000000, 32'h00000014); // Year should remain unchanged
        end
    endtask

    task test_write_month_disabled();
        begin
            wb_write(32'h00FF0000); // Disable month update
            check_combined_output(32'h00000000, 32'h00000000, 32'h00000014); // Year should remain unchanged
        end
    endtask

    task test_write_year_disabled();
        begin
            wb_write(32'h0000FF00); // Disable year update
            check_combined_output(32'h00000000, 32'h00000000, 32'h00000014); // Year should remain unchanged
        end
    endtask

    task test_write_all_disabled();
        begin
            wb_write(32'hFFFFFFFF); // Disable all updates
            check_combined_output(32'h00000000, 32'h00000000, 32'h00000014); // Year should remain unchanged
        end
    endtask

endmodule
