`timescale 1ns/1ps

module ziptimer_tb;

    localparam BW = 32;
    localparam VW = BW - 1;

    reg           i_clk;
    reg           i_rst;
    reg           i_ce;
    reg           i_wb_cyc;
    reg           i_wb_stb;
    reg           i_wb_we;
    reg  [BW-1:0] i_wb_data;

    wire          o_wb_ack;
    wire          o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire          o_int;

    integer checks = 0;

    // Independent reference state.
    reg           ref_running;
    reg           ref_auto_reload;
    reg  [VW-1:0] ref_reload_val;
    reg  [VW-1:0] ref_value;
    reg           ref_int;
    reg           ref_ack;

    ziptimer #(
        .BW         (BW),
        .VW         (VW),
        .RELOADABLE (1)
    ) dut (
        .i_clk      (i_clk),
        .i_rst      (i_rst),
        .i_ce       (i_ce),
        .i_wb_cyc   (i_wb_cyc),
        .i_wb_stb   (i_wb_stb),
        .i_wb_we    (i_wb_we),
        .i_wb_data  (i_wb_data),
        .o_wb_ack   (o_wb_ack),
        .o_wb_stall (o_wb_stall),
        .o_wb_data  (o_wb_data),
        .o_int      (o_int)
    );

    initial i_clk = 1'b0;
    always #5 i_clk = ~i_clk;

    task step;
        input          rst_in;
        input          ce_in;
        input          cyc_in;
        input          stb_in;
        input          we_in;
        input [BW-1:0] data_in;
        reg            wb_wr;
        reg            next_running;
        reg            next_auto_reload;
        reg   [VW-1:0] next_reload_val;
        reg   [VW-1:0] next_value;
        reg            next_int;
        reg            next_ack;
        begin
            @(negedge i_clk);
            i_rst     = rst_in;
            i_ce      = ce_in;
            i_wb_cyc  = cyc_in;
            i_wb_stb  = stb_in;
            i_wb_we   = we_in;
            i_wb_data = data_in;

            wb_wr = cyc_in & stb_in & we_in;

            // Compute expected next state from pre-edge reference state.
            next_running     = ref_running;
            next_auto_reload = ref_auto_reload;
            next_reload_val  = ref_reload_val;
            next_value       = ref_value;

            if (rst_in)
                next_running = 1'b0;
            else if (wb_wr)
                next_running = |data_in[VW-1:0];
            else if (ref_int && !ref_auto_reload)
                next_running = 1'b0;

            if (wb_wr)
                next_auto_reload = data_in[BW-1];

            if (wb_wr && data_in[BW-1] && (|data_in[VW-1:0]))
                next_reload_val = data_in[VW-1:0];

            if (wb_wr)
                next_value = data_in[VW-1:0];
            else if (ref_running && ce_in && !ref_int)
                next_value = ref_value - 1'b1;
            else if (ref_running && ref_auto_reload && ref_int)
                next_value = ref_reload_val;

            if (rst_in)
                next_int = 1'b0;
            else if (ce_in)
                next_int = ref_running && (ref_value == {{(VW-1){1'b0}}, 1'b1});
            else
                next_int = 1'b0;

            next_ack = cyc_in & stb_in;

            @(posedge i_clk);
            #1;
            ref_running     = next_running;
            ref_auto_reload = next_auto_reload;
            ref_reload_val  = next_reload_val;
            ref_value       = next_value;
            ref_int         = next_int;
            ref_ack         = next_ack;

            if (o_wb_stall !== 1'b0)
                $fatal(1, "FAIL: o_wb_stall must always be 0, actual=%b", o_wb_stall);
            if (o_wb_ack !== ref_ack)
                $fatal(1, "FAIL: o_wb_ack expected=%b actual=%b", ref_ack, o_wb_ack);
            if (o_int !== ref_int)
                $fatal(1, "FAIL: o_int expected=%b actual=%b (val=%h run=%b)",
                       ref_int, o_int, ref_value, ref_running);
            if (o_wb_data !== {ref_auto_reload, ref_value})
                $fatal(1, "FAIL: o_wb_data expected=%h actual=%h",
                       {ref_auto_reload, ref_value}, o_wb_data);

            checks = checks + 1;
        end
    endtask

    initial begin
        i_rst     = 1'b0;
        i_ce      = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        ref_running     = 1'b0;
        ref_auto_reload = 1'b0;
        ref_reload_val  = {VW{1'b0}};
        ref_value       = {VW{1'b0}};
        ref_int         = 1'b0;
        ref_ack         = 1'b0;

        // Verify power-on initial state: timer must not run before being configured.
        step(1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 32'h0);

        // Reset and idle read (r_value == 0, auto_reload == 0).
        step(1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 32'h0);
        step(1'b0, 1'b1, 1'b1, 1'b0, 1'b0, 32'h0); // cyc=1, stb=0 (no ack)
        step(1'b0, 1'b1, 1'b1, 1'b1, 1'b0, 32'h0); // read zero, auto_reload=0

        // One-shot countdown: load 4, auto_reload=0.
        step(1'b0, 1'b1, 1'b1, 1'b1, 1'b1, 32'h0000_0004);
        // Read non-zero while running with auto_reload=0.
        step(1'b0, 1'b1, 1'b1, 1'b1, 1'b0, 32'h0); // value 4 -> 3
        // Pause countdown with i_ce=0.
        step(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 32'h0); // value stays 3
        step(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 32'h0); // value stays 3
        // Resume countdown to zero -> o_int fires and timer stops.
        step(1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 32'h0); // 3 -> 2
        step(1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 32'h0); // 2 -> 1
        step(1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 32'h0); // 1 -> 0, o_int=1
        if (o_int !== 1'b1)
            $fatal(1, "FAIL: expected o_int=1 on one-shot terminal count");
        // Next cycle: o_int clears, running stops (no auto_reload).
        step(1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 32'h0);
        step(1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 32'h0);

        // Auto-reload mode: load 3 with MSB=1.
        step(1'b0, 1'b1, 1'b1, 1'b1, 1'b1, 32'h8000_0003);
        // Read non-zero with auto_reload=1.
        step(1'b0, 1'b1, 1'b1, 1'b1, 1'b0, 32'h0); // 3 -> 2
        step(1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 32'h0); // 2 -> 1
        step(1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 32'h0); // 1 -> 0, o_int=1
        if (o_int !== 1'b1)
            $fatal(1, "FAIL: expected o_int=1 on auto-reload period 1");
        // Read while r_value==0 and auto_reload==1 (and reloads to 3 on this posedge!).
        step(1'b0, 1'b1, 1'b1, 1'b1, 1'b0, 32'h0); // reload 0 -> 3, o_int=0
        if (o_wb_data !== 32'h8000_0003)
            $fatal(1, "FAIL: expected reload to 3, got %h", o_wb_data);
        // Let second period expire as well.
        step(1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 32'h0); // 3 -> 2
        step(1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 32'h0); // 2 -> 1
        step(1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 32'h0); // 1 -> 0, o_int=1
        if (o_int !== 1'b1)
            $fatal(1, "FAIL: expected o_int=1 on auto-reload period 2");
        // Interrupt cleared via i_ce=0 while reloading.
        step(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 32'h0);

        // Write zero value to stop timer explicitly.
        step(1'b0, 1'b1, 1'b1, 1'b1, 1'b1, 32'h0000_0000);
        step(1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 32'h0);

        // Start timer and abort with reset while running.
        step(1'b0, 1'b1, 1'b1, 1'b1, 1'b1, 32'h0000_0005);
        step(1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 32'h0);
        step(1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 32'h0);

        $display("PASS: ziptimer reference testbench (%0d checks)", checks);
        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "TIMEOUT: ziptimer reference testbench");
    end

endmodule
