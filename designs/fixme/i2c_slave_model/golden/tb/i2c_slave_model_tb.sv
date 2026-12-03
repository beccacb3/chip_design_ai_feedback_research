`timescale 1ns/1ps

module i2c_slave_model_tb;

    localparam [6:0] SLAVE_ADDR = 7'b001_0000;
    localparam [6:0] WRONG_ADDR = 7'b010_0101;
    localparam integer T_HALF   = 5000; // 5us half-period satisfies all I2C timing specs.

    reg  scl;
    reg  sda_drv; // 1 = release (high-Z), 0 = drive low
    wire sda;

    pullup (sda);
    assign sda = sda_drv ? 1'bz : 1'b0;

    integer checks = 0;

    i2c_slave_model #(.I2C_ADR(SLAVE_ADDR)) dut (
        .scl (scl),
        .sda (sda)
    );

    task i2c_start;
        begin
            // Ensure SDA=1, SCL=1, then falling edge on SDA while SCL=1.
            sda_drv = 1'b1;
            #T_HALF;
            scl = 1'b1;
            #T_HALF;
            sda_drv = 1'b0;
            #T_HALF;
            scl = 1'b0;
            #T_HALF;
        end
    endtask

    task i2c_stop;
        begin
            // Ensure SDA=0 while SCL=0, raise SCL, then rising edge on SDA while SCL=1.
            sda_drv = 1'b0;
            #T_HALF;
            scl = 1'b1;
            #T_HALF;
            sda_drv = 1'b1;
            #T_HALF;
        end
    endtask

    task i2c_write_byte;
        input  [7:0] data_byte;
        output       ack_received; // 1 = ACK (SDA pulled low), 0 = NACK (SDA high)
        integer i;
        begin
            for (i = 7; i >= 0; i = i - 1) begin
                sda_drv = data_byte[i];
                #T_HALF;
                scl = 1'b1;
                #T_HALF;
                scl = 1'b0;
                #T_HALF;
            end
            // 9th clock: release SDA and sample slave ACK.
            sda_drv = 1'b1;
            #T_HALF;
            scl = 1'b1;
            #(T_HALF / 2);
            ack_received = (sda === 1'b0);
            #(T_HALF / 2);
            scl = 1'b0;
            #T_HALF;
        end
    endtask

    task i2c_read_byte;
        input        send_ack; // 1 = master drives ACK (0), 0 = master drives NACK (1)
        output [7:0] data_byte;
        integer i;
        begin
            sda_drv   = 1'b1; // Release SDA so slave drives data.
            data_byte = 8'h00;
            for (i = 7; i >= 0; i = i - 1) begin
                #T_HALF;
                scl = 1'b1;
                #(T_HALF / 2);
                data_byte[i] = sda;
                #(T_HALF / 2);
                scl = 1'b0;
                #T_HALF;
            end
            // 9th clock: master drives ACK (0) or NACK (1).
            sda_drv = send_ack ? 1'b0 : 1'b1;
            #T_HALF;
            scl = 1'b1;
            #T_HALF;
            scl = 1'b0;
            #T_HALF;
            sda_drv = 1'b1;
        end
    endtask

    reg       ack;
    reg [7:0] rd0, rd1, rd2, rd3, rd_oob;

    initial begin
        scl     = 1'b1;
        sda_drv = 1'b1;
        #T_HALF;
        if (sda !== 1'b1)
            $fatal(1, "FAIL: SDA must be released high while idle at power-on");
        checks = checks + 1;

        // 1. Address mismatch: slave must NOT acknowledge.
        i2c_start();
        i2c_write_byte({WRONG_ADDR, 1'b0}, ack);
        if (ack !== 1'b0)
            $fatal(1, "FAIL: slave ACKed wrong address %h", WRONG_ADDR);
        checks = checks + 1;
        i2c_stop();

        // 2. Write 4 bytes to implemented memory addresses 0..3.
        i2c_start();
        i2c_write_byte({SLAVE_ADDR, 1'b0}, ack);
        if (ack !== 1'b1)
            $fatal(1, "FAIL: slave did not ACK write command");
        checks = checks + 1;

        i2c_write_byte(8'h00, ack); // mem_adr = 0 (<= 3)
        if (ack !== 1'b1)
            $fatal(1, "FAIL: slave did not ACK mem_adr 0x00");
        checks = checks + 1;

        i2c_write_byte(8'hA5, ack);
        if (ack !== 1'b1) $fatal(1, "FAIL: no ACK on data byte 0");
        checks = checks + 1;

        i2c_write_byte(8'h3C, ack);
        if (ack !== 1'b1) $fatal(1, "FAIL: no ACK on data byte 1");
        checks = checks + 1;

        i2c_write_byte(8'hF0, ack);
        if (ack !== 1'b1) $fatal(1, "FAIL: no ACK on data byte 2");
        checks = checks + 1;

        i2c_write_byte(8'h55, ack);
        if (ack !== 1'b1) $fatal(1, "FAIL: no ACK on data byte 3");
        checks = checks + 1;
        i2c_stop();

        // 3. Set mem_adr to 0x00, repeated START, multi-byte READ of all 4 bytes, ending with NACK.
        i2c_start();
        i2c_write_byte({SLAVE_ADDR, 1'b0}, ack);
        if (ack !== 1'b1) $fatal(1, "FAIL: no ACK on write-address phase");
        i2c_write_byte(8'h00, ack);
        if (ack !== 1'b1) $fatal(1, "FAIL: no ACK on mem_adr 0x00 for read");
        checks = checks + 1;

        // Repeated START -> Read command.
        i2c_start();
        i2c_write_byte({SLAVE_ADDR, 1'b1}, ack);
        if (ack !== 1'b1) $fatal(1, "FAIL: no ACK on read command");
        checks = checks + 1;

        i2c_read_byte(1'b1, rd0); // ACK -> continue
        i2c_read_byte(1'b1, rd1); // ACK -> continue
        i2c_read_byte(1'b1, rd2); // ACK -> continue
        i2c_read_byte(1'b0, rd3); // NACK -> stop reading

        if (rd0 !== 8'hA5) $fatal(1, "FAIL: read[0] expected=a5 actual=%h", rd0);
        if (rd1 !== 8'h3C) $fatal(1, "FAIL: read[1] expected=3c actual=%h", rd1);
        if (rd2 !== 8'hF0) $fatal(1, "FAIL: read[2] expected=f0 actual=%h", rd2);
        if (rd3 !== 8'h55) $fatal(1, "FAIL: read[3] expected=55 actual=%h", rd3);
        checks = checks + 4;
        i2c_stop();

        // 4. Write to acknowledged out-of-range address (0x08: 3 < adr <= 15).
        i2c_start();
        i2c_write_byte({SLAVE_ADDR, 1'b0}, ack);
        if (ack !== 1'b1) $fatal(1, "FAIL: no ACK on write cmd for 0x08");
        i2c_write_byte(8'h08, ack);
        if (ack !== 1'b1) $fatal(1, "FAIL: expected ACK for mem_adr 0x08 (<= 15)");
        checks = checks + 1;
        i2c_stop();

        // 5. Write to rejected address (0x10: adr > 15) -> slave NACKs mem_adr,
        //    then repeated START read exercises read_data_complete_invalid (mem_adr > 0x0F).
        i2c_start();
        i2c_write_byte({SLAVE_ADDR, 1'b0}, ack);
        if (ack !== 1'b1) $fatal(1, "FAIL: no ACK on write cmd for 0x10");
        i2c_write_byte(8'h10, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: expected NACK for mem_adr 0x10 (> 15)");
        checks = checks + 1;

        i2c_start();
        i2c_write_byte({SLAVE_ADDR, 1'b1}, ack);
        if (ack !== 1'b1) $fatal(1, "FAIL: no ACK on read cmd after mem_adr 0x10");
        i2c_read_byte(1'b0, rd_oob);
        checks = checks + 1;
        i2c_stop();

        $display("PASS: i2c_slave_model reference testbench (%0d checks)", checks);
        $finish;
    end

    initial begin
        #10000000;
        $fatal(1, "TIMEOUT: i2c_slave_model reference testbench");
    end

endmodule
