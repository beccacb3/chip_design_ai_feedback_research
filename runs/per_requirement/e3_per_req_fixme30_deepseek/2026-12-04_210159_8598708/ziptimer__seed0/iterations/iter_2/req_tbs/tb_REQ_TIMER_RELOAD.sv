module tb_REQ_TIMER_RELOAD;
    parameter BW = 32;
    parameter RELOADABLE = 1;
    
    reg i_clk = 0;
    reg i_rst = 1;
    reg i_ce = 0;
    reg i_wb_cyc = 0;
    reg i_wb_stb = 0;
    reg i_wb_we = 0;
    reg [BW-1:0] i_wb_data = 0;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;
    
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
    
    always #5 i_clk = ~i_clk;
    
    task wb_write(input [BW-1:0] data);
        begin
            @(posedge i_clk);
            #1;
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            wait(o_wb_ack == 1);
            @(posedge i_clk);
            #1;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(posedge i_clk);
            #1;
        end
    endtask
    
    task wb_read(output [BW-1:0] data);
        begin
            @(posedge i_clk);
            #1;
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            wait(o_wb_ack == 1);
            data = o_wb_data;
            @(posedge i_clk);
            #1;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            @(posedge i_clk);
            #1;
        end
    endtask
    
    task run_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge i_clk);
                #1;
            end
        end
    endtask
    
    task reset_dut;
        begin
            i_rst = 1;
            i_ce = 0;
            run_cycles(2);
            i_rst = 0;
            run_cycles(2);
        end
    endtask
    
    task test_reload_on_zero;
        reg [BW-1:0] read_data;
        reg [BW-1:0] reload_val;
        begin
            $display("Testing reload_on_zero scenario...");
            
            reset_dut;
            
            if (o_int !== 0) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt should be 0 after reset");
            if (o_wb_stall !== 0) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Stall should be 0");
            
            // Test 1: reload value = 0, auto_reload enabled
            reload_val = 0;
            wb_write((1 << (BW-1)) | reload_val);
            wb_write(3);
            
            i_ce = 1;
            run_cycles(3);
            
            if (o_int !== 1) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt should be asserted after countdown");
            
            wb_read(read_data);
            if (read_data !== 0) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Timer should reload to 0, got %0d", read_data);
            
            run_cycles(1);
            
            if (o_int !== 0) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt should be cleared after reload");
            
            wb_read(read_data);
            if (read_data !== 0) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Timer value mismatch after reload, got %0d", read_data);
            
            // Test 2: reload value = 2, auto_reload enabled
            reload_val = 2;
            wb_write((1 << (BW-1)) | reload_val);
            wb_write(1);
            
            i_ce = 1;
            run_cycles(1);
            
            if (o_int !== 1) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt should be asserted for second test");
            
            wb_read(read_data);
            if (read_data !== 2) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Timer should reload to 2, got %0d", read_data);
            
            run_cycles(2);
            
            if (o_int !== 1) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt should be asserted after second countdown");
            
            wb_read(read_data);
            if (read_data !== 2) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Timer should reload to 2 again, got %0d", read_data);
            
            i_ce = 0;
            run_cycles(2);
            
            $display("reload_on_zero scenario passed");
        end
    endtask
    
    task test_no_reload_without_auto;
        reg [BW-1:0] read_data;
        reg [BW-1:0] reload_val;
        begin
            $display("Testing no_reload_without_auto scenario...");
            
            reset_dut;
            
            // Test: reload value = 5, auto_reload disabled
            reload_val = 5;
            wb_write(reload_val);  // MSB=0 means no auto_reload
            wb_write(2);
            
            i_ce = 1;
            run_cycles(2);
            
            if (o_int !== 1) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt should be asserted without auto_reload");
            
            wb_read(read_data);
            if (read_data !== 0) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Timer should stay at 0 without auto_reload, got %0d", read_data);
            
            run_cycles(3);
            
            wb_read(read_data);
            if (read_data !== 0) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Timer should remain at 0 without auto_reload, got %0d", read_data);
            
            if (o_int !== 1) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt should remain asserted without auto_reload");
            
            i_ce = 0;
            run_cycles(2);
            
            $display("no_reload_without_auto scenario passed");
        end
    endtask
    
    initial begin
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        
        run_cycles(2);
        
        test_reload_on_zero;
        test_no_reload_without_auto;
        
        $display("PASS: [REQ_TIMER_RELOAD]");
        $finish;
    end
    
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test timeout");
    end
    
endmodule
