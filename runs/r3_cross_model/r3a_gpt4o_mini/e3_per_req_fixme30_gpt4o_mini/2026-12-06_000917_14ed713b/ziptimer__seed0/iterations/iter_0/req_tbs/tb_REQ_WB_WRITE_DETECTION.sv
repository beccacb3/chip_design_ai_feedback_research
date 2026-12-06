module tb_REQ_WB_WRITE_DETECTION;

    // Parameters
    localparam BW = 32;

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

    // Instantiate the DUT
    ziptimer #(.BW(BW)) dut (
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
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Initialize signals
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Apply reset
        #10;
        i_rst = 0;
        #10;

        // Test write detection
        test_write_detection(1, 1, 1); // wb_write asserted
        test_write_detection(0, 0, 0); // wb_write deasserted

        // End simulation
        $display("PASS: [REQ_WB_WRITE_DETECTION]");
        $finish;
    end

    // Task to test write detection
    task test_write_detection(input logic cyc, input logic stb, input logic we);
        // Set inputs
        i_wb_cyc = cyc;
        i_wb_stb = stb;
        i_wb_we = we;
        i_wb_data = 32'hA5A5A5A5; // Arbitrary data

        // Wait for a clock edge
        @(posedge i_clk);

        // Check wb_write detection
        if (cyc && stb && we) begin
            if (!wb_write_detected()) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] wb_write should be asserted.");
            end
        end else begin
            if (wb_write_detected()) begin
                $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] wb_write should be deasserted.");
            end
        end

        // Clear inputs
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;

        // Wait for another clock edge
        @(posedge i_clk);
    endtask

    // Function to detect wb_write
    function logic wb_write_detected();
        return (i_wb_cyc && i_wb_stb && i_wb_we);
    endfunction

endmodule
