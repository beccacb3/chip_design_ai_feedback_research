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
        
        // Reset the DUT
        #10;
        i_rst = 0; // Release reset
        #10;

        // Test case 1: Interrupt generation
        write_timer(3, 1);
        i_ce = 1; // Enable counting
        
        // Wait for the timer to reach zero
        wait_for_interrupt();
        
        // Check if interrupt is asserted
        if (!o_int) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Interrupt not asserted when timer reached zero");
        end
        
        // Clear interrupt by resetting
        i_rst = 1;
        #10;
        i_rst = 0;
        
        // Test case 2: Interrupt cleared on reset
        if (o_int) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Interrupt not cleared after reset");
        end
        
        // Test case 3: Interrupt cleared when clock enable is deasserted
        write_timer(3, 1);
        i_ce = 1; // Enable counting
        wait_for_interrupt();
        
        // Check if interrupt is asserted
        if (!o_int) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Interrupt not asserted when timer reached zero");
        end
        
        // Disable clock enable
        i_ce = 0;
        
        // Wait a few clock cycles to allow DUT to process
        #20;
        
        // Check if interrupt is cleared
        if (o_int) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Interrupt not cleared when clock enable is deasserted");
        end
        
        // If all checks pass
        $display("PASS: [REQ_INTERRUPT_GENERATION]");
        $finish;
    end

    // Task to write timer value and enable auto-reload
    task write_timer(input logic [BW-1:0] value, input logic auto_reload);
        begin
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {auto_reload, value[BW-2:0]}; // MSB for auto-reload
            #10; // Wait for a clock cycle
            i_wb_stb = 0;
            i_wb_cyc = 0;
            #10; // Wait for acknowledgment
            while (!o_wb_ack) #5; // Wait for ack
        end
    endtask

    // Task to wait for interrupt with timeout
    task wait_for_interrupt();
        integer timeout;
        begin
            timeout = 100; // Set a timeout limit
            while (!o_int && timeout > 0) begin
                #10; // Wait until interrupt is asserted
                timeout--;
            end
            if (timeout == 0) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] Timeout waiting for interrupt");
            end
        end
    endtask

endmodule
