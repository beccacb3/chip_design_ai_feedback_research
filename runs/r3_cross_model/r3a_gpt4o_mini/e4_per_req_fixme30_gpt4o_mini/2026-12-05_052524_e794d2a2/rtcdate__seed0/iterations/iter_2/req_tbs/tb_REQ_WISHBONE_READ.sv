module tb_REQ_WISHBONE_READ;

    // Parameters for the testbench
    localparam CLK_PERIOD = 10; // Clock period in time units
    localparam INITIAL_YEAR = 2023;
    localparam INITIAL_MONTH = 1;
    localparam INITIAL_DAY = 1;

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
        i_wb_data = 0;

        // Wait for a few clock cycles
        #(CLK_PERIOD * 2);

        // Set initial date
        set_date(INITIAL_YEAR, INITIAL_MONTH, INITIAL_DAY);

        // Perform read operation
        read_date();

        // Check the acknowledgment signal
        wait_for_ack();

        // Check the output data format
        check_output_data(INITIAL_YEAR, INITIAL_MONTH, INITIAL_DAY);

        // Check the stall signal
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WISHBONE_READ] Stall signal asserted.");
        end

        // End of tests
        $display("PASS: [REQ_WISHBONE_READ]");
        $finish;
    end

    // Task to set the date
    task set_date(input int year, input int month, input int day);
        begin
            // Write the date to the DUT
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {2'b00, year[15:0], 3'b000, month[3:0], 2'b00, day[3:0]};
            #(CLK_PERIOD); // Wait for a clock cycle
            i_wb_stb = 0;
            #(CLK_PERIOD); // Wait for a clock cycle
            i_wb_cyc = 0;
            #(CLK_PERIOD); // Wait for a clock cycle
        end
    endtask

    // Task to perform a read operation
    task read_date();
        begin
            // Initiate read operation
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0; // Read operation
            #(CLK_PERIOD); // Wait for a clock cycle
            i_wb_stb = 0;
            #(CLK_PERIOD); // Wait for a clock cycle
            i_wb_cyc = 0;
            #(CLK_PERIOD); // Wait for a clock cycle
        end
    endtask

    // Task to wait for acknowledgment
    task wait_for_ack();
        begin
            // Wait for acknowledgment to be asserted
            wait(o_wb_ack);
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Acknowledgment not asserted.");
            end
        end
    endtask

    // Task to check the output data
    task check_output_data(input int expected_year, input int expected_month, input int expected_day);
        reg [31:0] expected_data;
        begin
            expected_data = {2'b00, expected_year[15:0], 3'b000, expected_month[3:0], 2'b00, expected_day[3:0]};
            if (o_wb_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_WISHBONE_READ] Output data mismatch. Expected: %h, Got: %h", expected_data, o_wb_data);
            end
        end
    endtask

endmodule
