module tb_REQ_INTERRUPT_GENERATION;

    // Parameters
    localparam BW = 32;
    
    // DUT signals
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

        // Reset DUT
        #10;
        i_rst = 0; // Release reset
        #10;

        // Test case 1: Interrupt generation
        // Set timer value to 3 and enable counting
        write_timer(3, 1);
        i_ce = 1; // Enable counting

        // Wait for the timer to reach zero
        wait_for_interrupt();
        if (!o_int) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Interrupt not asserted when timer reached zero.");
        end

        // Test case 2: Interrupt cleared by reset
        i_rst = 1; // Assert reset
        #10;
        i_rst = 0; // Release reset
        if (o_int) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Interrupt not cleared after reset.");
        end

        // Test case 3: Interrupt cleared when clock enable is deasserted
        write_timer(3, 1);
        i_ce = 1; // Enable counting
        wait_for_interrupt();
        if (!o_int) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Interrupt not asserted when timer reached zero.");
        end
        i_ce = 0; // Disable counting
        #10; // Wait for a clock cycle
        if (o_int) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Interrupt not cleared after disabling clock enable.");
        end

        // If all tests pass
        $display("PASS: [REQ_INTERRUPT_GENERATION]");
        $finish;
    end

    // Task to write timer value and enable auto-reload
    task write_timer(input logic [BW-1:0] value, input logic auto_reload);
        begin
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {auto_reload, value[BW-2:0]}; // Set auto-reload in MSB
            #10; // Wait for a clock cycle
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Write operation not acknowledged.");
            end
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            #10; // Wait for a clock cycle
        end
    endtask

    // Task to wait for interrupt
    task wait_for_interrupt();
        begin
            wait(o_int);
            #10; // Wait for a clock cycle after interrupt
        end
    endtask

endmodule
