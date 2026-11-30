`timescale 1ns/1ps
module uart_rxsm_tb;

    reg Rst = 1;
    reg Clk = 0;
    reg CE_16x = 1;
    reg Len = 0;
    reg NumStop = 0;
    reg ParEn = 0;
    reg [1:0] Par = 0;
    reg RxD = 1;

    wire [8:0] RD;
    wire WE_RHR;
    wire RxWait, RxIdle, RxStart;
    wire RxShift, RxParity, RxStop, RxError;

    integer received = 0;
    integer checks = 0;
    reg [8:0] last_received;

    UART_RXSM dut (.*);

    always #10 Clk = ~Clk;

    // Monitor the public receive interface.
    always @(posedge Clk) begin
        #3;
        if (!Rst && WE_RHR === 1'b1) begin
            received = received + 1;
            last_received = RD;
        end
    end

    task send_bit(input value);
        begin
            @(negedge Clk);
            RxD = value;
            repeat (16) @(posedge Clk);
            #4;
        end
    endtask

    task send_frame(
        input [7:0] data,
        input integer bits,
        input parity_enable,
        input [1:0] parity_mode,
        input two_stops,
        input bad_parity,
        input bad_stop
    );
        integer b;
        integer before_count;
        reg parity_bit;
        reg [7:0] expected_data;

        begin
            @(negedge Clk);

            // Original RTL uses Len=0 for eight bits
            // and Len=1 for seven bits.
            Len = (bits == 7);
            ParEn = parity_enable;
            Par = parity_mode;
            NumStop = two_stops;

            RxD = 1;
            repeat (32) @(posedge Clk);
            #4;

            if (RxIdle !== 1)
                $fatal(1, "FAIL: receiver not idle");

            before_count = received;

            expected_data =
                (bits == 7) ? (data & 8'h7f) : data;

            case (parity_mode)
                0: parity_bit = ~(^expected_data);
                1: parity_bit = ^expected_data;
                2: parity_bit = 0;
                3: parity_bit = 1;
            endcase

            send_bit(0);

            for (b = 0; b < bits; b = b + 1)
                send_bit(data[b]);

            if (parity_enable)
                send_bit(parity_bit ^ bad_parity);

            send_bit(!bad_stop);

            if (two_stops)
                send_bit(1);

            send_bit(1);
            send_bit(1);

            if (received != before_count + 1)
                $fatal(1,
                    "FAIL: receive count expected=%0d actual=%0d",
                    before_count+1,received);

            if (last_received !==
                {(bad_parity | bad_stop),expected_data})
                $fatal(1,
                    "FAIL: UART data=%h expected=%h actual=%h",
                    data,
                    {(bad_parity | bad_stop),expected_data},
                    last_received);

            if (RxIdle !== 1)
                $fatal(1, "FAIL: receiver did not recover");

            checks = checks + 1;
        end
    endtask

    initial begin
        repeat (4) @(posedge Clk);
        #4;

        if (RD !== 0 || WE_RHR !== 0)
            $fatal(1, "FAIL: UART reset");

        @(negedge Clk);
        Rst = 0;

        // Eight-bit reception without parity.
        send_frame(8'h00,8,0,0,0,0,0);
        send_frame(8'hff,8,0,0,0,0,0);
        send_frame(8'ha5,8,0,0,0,0,0);
        send_frame(8'h5a,8,0,0,1,0,0);

        // All supported parity modes.
        send_frame(8'h35,8,1,0,0,0,0);
        send_frame(8'h36,8,1,1,0,0,0);
        send_frame(8'h81,8,1,2,0,0,0);
        send_frame(8'h42,8,1,3,1,0,0);

        // Seven-bit reception with parity.
        send_frame(8'h55,7,1,0,0,0,0);
        send_frame(8'h7f,7,1,1,1,0,0);

        // Error detection and subsequent recovery.
        send_frame(8'h96,8,1,1,0,1,0);
        send_frame(8'h69,8,0,0,0,0,1);
        send_frame(8'hc3,8,0,0,0,0,0);

        // Disabled sampling must not accept a start bit.
        @(negedge Clk);
        CE_16x = 0;
        RxD = 0;

        repeat (32) @(posedge Clk);
        #4;

        if (RxIdle !== 1 || WE_RHR !== 0)
            $fatal(1, "FAIL: disabled sampling");

        @(negedge Clk);
        RxD = 1;
        CE_16x = 1;

        send_frame(8'h3c,8,0,0,0,0,0);

        $display(
            "PASS: uart_rxsm reference testbench (%0d frames)",
            checks
        );

        $finish;
    end

    initial begin
        #1000000;
        $fatal(1, "TIMEOUT: uart_rxsm");
    end

endmodule
