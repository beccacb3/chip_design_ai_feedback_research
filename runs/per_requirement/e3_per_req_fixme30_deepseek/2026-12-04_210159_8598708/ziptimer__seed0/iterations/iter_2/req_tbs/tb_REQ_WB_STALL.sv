`timescale 1ns/1ps

module tb_REQ_WB_STALL;
    parameter BW = 32;
    
    // DUT signals
    reg i_clk = 0;
    reg i_rst = 0;
    reg i_ce = 0;
    reg i_wb_cyc = 0;
    reg i_wb_stb = 0;
    reg i_wb_we = 0;
    reg [BW-1:0] i_wb_data = 0;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;
    
    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(1)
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
    
    // Task to perform a Wishbone write
    task wb_write(input [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            #1;
            if (o_wb_stall !== 0)
                $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted during write operation");
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to perform a Wishbone read
    task wb_read();
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            #1;
            if (o_wb_stall !== 0)
                $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted during read operation");
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        integer i;
        
        // Reset DUT
        i_rst = 1;
        #20;
        i_rst = 0;
        #10;
        
        // Check stall is deasserted after reset
        if (o_wb_stall !== 0)
            $fatal(1, "FAIL: [REQ_WB_STALL] Stall not deasserted after reset");
        
        // Test stall during various operations
        // 1. Write operation
        wb_write(32'h00000010);
        if (o_wb_stall !== 0)
            $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted after write");
        
        // 2. Read operation
        wb_read();
        if (o_wb_stall !== 0)
            $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted after read");
        
        // 3. Multiple consecutive writes
        for (i = 0; i < 5; i = i + 1) begin
            wb_write(32'h00000020 + i);
            if (o_wb_stall !== 0)
                $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted during consecutive writes");
        end
        
        // 4. Write with timer running
        i_ce = 1;
        wb_write(32'h00000030);
        if (o_wb_stall !== 0)
            $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted while timer running");
        
        // 5. Read while timer running
        wb_read();
        if (o_wb_stall !== 0)
            $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted while timer running during read");
        
        // 6. Write with auto-reload enabled
        wb_write(32'h80000040); // MSB set for auto-reload
        if (o_wb_stall !== 0)
            $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted with auto-reload write");
        
        // 7. Read after auto-reload configuration
        wb_read();
        if (o_wb_stall !== 0)
            $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted after auto-reload read");
        
        // 8. Write with timer at zero
        // Let timer count down to zero
        #100;
        wb_write(32'h00000001);
        #20;
        wb_write(32'h00000002);
        if (o_wb_stall !== 0)
            $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted during write near zero");
        
        // 9. Continuous stall check during idle
        #50;
        if (o_wb_stall !== 0)
            $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted during idle");
        
        // 10. Check stall during back-to-back operations
        wb_write(32'h00000010);
        wb_read();
        wb_write(32'h00000020);
        wb_read();
        if (o_wb_stall !== 0)
            $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted during back-to-back operations");
        
        // Final check
        if (o_wb_stall !== 0)
            $fatal(1, "FAIL: [REQ_WB_STALL] Stall not deasserted at end of test");
        
        $display("PASS: [REQ_WB_STALL]");
        $finish;
    end
    
    // Continuous monitoring of stall signal
    always @(posedge i_clk) begin
        if (o_wb_stall !== 0)
            $fatal(1, "FAIL: [REQ_WB_STALL] Stall asserted at clock edge");
    end
    
endmodule
